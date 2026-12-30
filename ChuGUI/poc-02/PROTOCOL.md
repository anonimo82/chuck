# Reproducing the Linux CLI diagnostic

From the repository root in an X11/xcb desktop session with the desired
ALSA default routed through PipeWire, run `bash ChuGUI/poc-02/linux.sh`.
Use the already built src/chuck and dynamic Qt 6 Widgets. Requires Bash,
Python 3, patch, unzip, CMake, Ninja, a C++ compiler and PipeWire CLI tools.
Expect six audible, quiet 440 Hz tones and three automated Qt windows.
Leave the windows and routing untouched. Each invocation uses a fresh
build/ChuGUI directory. Preserve that directory, especially on failure.
The command automates the individual steps used during development.

## Signal and routing

The README's no-input setting describes intent. In this CLI,
src/host/chuck_main.cpp parses --in:0 as two input channels. Neither
script uses adc. pw-record starts disconnected (--target=0). Match the
authenticated client PID, node and FL/FR ports, link only the ChucK outputs,
then verify incoming links and identify the playback sink. This is a
software tap before hardware. Routing is checked at startup only.
The same VM, output device and requested buffer are used in each pair.
Do not use the CLI probe in miniAudicle or with ChuGL.

## Timeline in VM seconds

- At 0 start synthesis and activate the hook. At 2 request the window and
  dialog. At 3 verify visibility, start the Event receiver and send one
  notification after 1 ms. Verify delivery before releasing the reference.
- At 3.5 submit 512 updates without advancing logical time. The consumer may
  drain during submission, so accepted requests can exceed queue capacity.
  Check refusals, clicks and acknowledgements after one second.
- From 4.5 to 37.5 submit 50 updates/s. Check heartbeat and visibility
  each second. Command 6 checks the Linux main thread and visible nonmodal
  dialog, edits text, clicks, resizes and periodically sends synthetic drag
  entry and drop events. Verify the resulting text. No manual input tested.
- At 38 close, at 38.5 destroy, at 39 check totals, finish at 40.
  The VM advances time independently. No GUI waits, locks or retries in the
  repeated producer path. The kit allocates the Event buffer once.
  Instrumentation stores up to 4096 timings on the GUI side, logged at quit.

## Reading evidence.txt

The unchanged kit analyzer compares seconds 5–35 of each WAV using 3000
10 ms windows and 10% of the paired baseline median RMS. report.py also
checks identical stereo samples and flags adjacent jumps above 30 PCM16
units, derived from the nominal sine slope plus rounding. Frame offsets
start at the analysis window. This can miss small phase slips. Neither
metric counts driver xruns or establishes their cause.

pw-top observations span the run, including startup, separately from
the WAV window. ERR is sampled per node, never summed across snapshots.
BUSY is sampled graph processing time for the ChucK playback node, excluding
uninitialized 0/0 rows. It is not a VM callback profile. All time vectors
are nearest-rank p50/p95/p99/max in microseconds. Command timing uses a
monotonic clock from just before queue submission through widget operations,
excluding subsequent event processing, paint and display latency.
STRESS_STATS fields are accepted burst, overflow, clicks, acknowledgements,
heartbeat at last periodic check and delivered Event flag.
