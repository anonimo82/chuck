"""Run one isolated Linux CLI lifecycle probe from the build directory."""
from pathlib import Path
import os
import signal
import subprocess as sp
import sys
import time

here = Path(__file__).resolve().parent
kit = Path.cwd() / 'ChuGUI_POC_R1/tests'
case, label = sys.argv[1:]
scripts = {'kit': [kit/'cli_lifecycle.ck'], 'interrupt': [kit/'cli_interactive.ck'],
           'close': [here/'close.ck', here/'audio.ck'], 'cycles': [here/'cycles.ck'],
           'control': [str(here/'cycles.ck') + ':control']}
args = [here.parents[1]/'src/chuck', '--chugin-path-packages:', '--chugin-path-user:',
        '--chugin-path-system:' + str(Path.cwd()/'out/chugins'), '--chugin-load:on',
        '--srate:48000', '--bufsize:256', '--in:0', '--out:2', *scripts[case]]
path = Path(label + '.log')
env = dict(os.environ, QT_QPA_PLATFORM='xcb')
if case == "interrupt" and os.environ.get("TEST_ADAPTER") == "1":
    env["POC03_SIGNAL_TEST"] = "1"
if os.environ.get("TEST_LEAKS") == "1":
    env["LD_PRELOAD"] = "liblsan.so.0"
    env["LSAN_OPTIONS"] = "exitcode=23:fast_unwind_on_malloc=0:malloc_context_size=6"
print(args, flush=True)
with path.open('x') as log:
    proc = sp.Popen(args, stdout=log, stderr=sp.STDOUT, env=env)
    try:
        if case in ('interrupt', 'close'):
            for _ in range(100):
                if proc.poll() is not None:
                    raise RuntimeError('early exit')
                marker = 'INTERACTIVE:' if case == 'interrupt' else 'WINDOW_READY'
                if marker in path.read_text():
                    break
                time.sleep(.05)
            else:
                raise RuntimeError('window timeout')
            if case == 'interrupt':
                proc.send_signal(signal.SIGINT)
            else:
                ids = sp.check_output(['xdotool','search','--onlyvisible','--all',
                                       '--pid',str(proc.pid),'--name','^ChuGUI POC - isolated ChucK CLI$'],
                                      timeout=3).split()
                if len(ids) != 1:
                    raise RuntimeError(ids)
                sp.run([str(Path.cwd()/'close'),ids[0]],check=True,timeout=3)
        code = proc.wait(timeout=100 if case == "kit" or "LSAN_OPTIONS" in env else 45)
        print(label, 'exit', code, file=log)
    finally:
        if proc.poll() is None:
            print('TIMEOUT_OR_ABORT',file=log)
            proc.kill()
            proc.wait()
data = path.read_text()
markers = {'kit':['POC_CLI_LIFECYCLE_OK','generation 10'], 'interrupt':['cleaning up'],
           'close':['CLOSE_OK','AUDIO_SURVIVED'], 'cycles':['CYCLES_OK 100 302','EVENT_OK'],
           'control':['CYCLES_OK 100 300','CONTROL_NO_EVENT']}[case]
totals = {'cycles': '100 100', 'control': '100 100', 'kit': '10 1',
          'interrupt': '1 1', 'close': '1 0'}
if 'TOTAL_RELEASED' in data or case in ('cycles', 'control'):
    markers.append('TOTAL_RELEASED ' + totals[case] + ' failed=0')
if (code != (130 if case == 'interrupt' else 0) or 'POC_FAIL' in data
        or not all(m in data for m in markers + ['POC_QT_QUIT_OK'])):
    sys.exit('lifecycle check failed: ' + label)
