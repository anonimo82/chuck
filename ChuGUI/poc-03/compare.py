"""Audit matched POC-03 reports without suppressing process-wide findings."""
from collections import Counter
from pathlib import Path
import re
import sys


def summarize(path):
    text = path.read_text()
    if 'Too many leaks' in text or 'POC_FAIL' in text:
        raise ValueError(f'Incomplete run: {path}')
    total = re.search(r'SUMMARY: LeakSanitizer: (\d+) byte.*? in (\d+) allocation', text)
    if not total:
        raise ValueError(f'Missing report: {path}')
    sites = Counter()
    count = 0
    for block in text.split('\n\n'):
        leak = re.search(r'(Direct|Indirect) leak of (\d+) byte.*? in (\d+) object', block)
        if not leak:
            continue
        frame = re.search(r'    #1 0x[0-9a-f]+ (.+)', block)
        if not frame:
            raise ValueError(f'Missing call site: {path}')
        # Compare module-relative offsets across ASLR, retain unsymbolized sites.
        label = frame[1].split(' (BuildId:')[0].strip()
        site = re.search(r'\(([^()]+\+0x[0-9a-f]+)\)', label)
        key = Path(site[1]).name if site else label
        sites[leak[1], key] += int(leak[2])
        count += int(leak[3])
    if (sum(sites.values()), count) != tuple(map(int, total.groups())):
        raise ValueError(f'Inconsistent totals: {path}')
    print(path.stem, sum(sites.values()), count, len(sites))
    return sites


for directory in map(Path, sys.argv[1:]):
    print(directory.name)
    if (directory/'4.log').exists():
        for n in ('0','1','4'):
            path = directory/f'{n}.log'
            text = path.read_text()
            if f'REGISTERED {n}' not in text or 'BASE_OK' not in text:
                raise ValueError(f'failed registration: {path}')
            summarize(path)
            for func in ('ck_begin_class', 'ck_add_sfun', 'ck_add_arg'):
                blocks = [b for b in text.split('\n\n') if f' in {func}(' in b]
                sizes = [int(re.search(r'leak of (\d+) byte', b)[1]) for b in blocks]
                print(n, func, sum(sizes))
        continue
    if 'MEASUREMENTS_COMPLETE' not in (directory/'summary.log').read_text():
        raise ValueError('unfinished series')
    reports = {n: summarize(directory/f'{n}.log') for n in ('bare','loaded','0','1','100','300')}
    for a,b in [('bare','loaded'), ('loaded','0'), ('0','1'), ('1','100'), ('1','300')]:
        changes = reports[b].copy()
        changes.subtract(reports[a])
        print(a, 'to', b, 'bytes by site', [(k,v) for k,v in changes.items() if v])
    heap = (directory/'heap.log').read_text()
    points = [tuple(map(int, row)) for row in re.findall(
        r'^RELEASED (\d+) (\d+) heap=(\d+) fd=(\d+)', heap, re.M)]
    if [(n,d) for n,d,_,_ in points] != [(n,n) for n in range(10,601,10)]:
        raise ValueError('missing destruction sample')
    print('heap (cycle,bytes)', [(n,h) for n,_,h,_ in points if n==10 or n%100==0])
    print('open files', sorted({f for *_,f in points}))
