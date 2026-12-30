"""Regression check for the registration sites, independent of global leak totals."""
from pathlib import Path
import re
import sys

sites = ('ck_begin_class', 'ck_add_sfun', 'ck_add_mfun', 'ck_add_arg',
         'ck_add_ctor', 'ck_add_dtor', 'ck_add_mvar', 'ck_add_svar')


def audit(path, n):
    text = path.read_text()
    if ('Too many leaks' in text or f'REGISTERED {n}' not in text or
            'BASE_OK' not in text or 'AddressSanitizer' in text):
        raise ValueError(f'Incomplete control: {path}')
    total = re.search(r'SUMMARY: LeakSanitizer: (\d+) byte', text)
    if not total:
        raise ValueError(f'Expected an instrumented Linux control: {path}')
    allocated = 0
    direct = 0
    for block in text.split('\n\n'):
        entry = re.search(r'(Direct|Indirect) leak of (\d+) byte', block)
        if not entry:
            continue
        size = int(entry[2])
        allocated += size
        if entry[1] == 'Direct' and ' in checked_malloc ' in block:
            direct += size
        for site in sites:
            if f' in {site}(' in block:
                raise ValueError(f'{path}: {site} retained {size} bytes')
    if allocated != int(total[1]):
        raise ValueError(f'Partial report: {path}')
    print(f'classes={n} registration=0 checked_malloc={direct} process={allocated}')
    return direct


root = Path(sys.argv[1])
a, b, c = [audit(root / f'{n}.log', n) for n in (0, 1, 4)]
# Detect the exact linear growth from two temporary 24-byte name lists.
if b - a == 48 and c - a == 192:
    raise ValueError('argument-name growth reproduced')
