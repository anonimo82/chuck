# POC-02 Linux CLI

Prerequisite POC-04 Linux c07e85d5. R1 assigns no production R4 IDs to
this gate. The test uses an isolated CLI, the kit's existing VM methods,
a bounded SPSC queue and one retained Event. No changes to the host or ChuGL.

Test-only command 6 requests one text update, programmatic button click
and resize on the Qt main thread. A successful command returns 1 for
enqueued, 0 for refusal. The queue holds 127 requests, with at most 32
consumed per hook. The VM never waits synchronously for Qt. The GUI
owns its widgets. A separate one-shot notification holds one VM reference
until confirmed delivery. Test timing uses milliseconds unless specified.
The main-thread check uses Linux process and thread IDs.

Measure three paired 40 s runs with the same core, ALSA device, 48 kHz,
256 requested frames, stereo, no input. Connect pw-record only to the
test process output ports. Evaluate the middle 30 s using the unmodified
R1 amplitude diagnostic. PipeWire ERR and graph timing are separate
observations, not hardware latency or direct VM callback measurements.
