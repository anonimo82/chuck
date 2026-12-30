# POC-03 Linux CLI

R1 piano_PR and grafo_dipendenze, POC-02 Linux prerequisite 8f7d5926.
BACK-009 and kit docs/RESULTS_TEMPLATE.md §03. No production R4 IDs.
Use an isolated CLI only. Baseline is the pristine ten-generation test.
Probe a separate top-level audio shred, native window close, 100 Qt
generations, pending Event during sender removal, normal exit and SIGINT.
Timeout, unexpected termination or missing cleanup cannot pass.

Test-only PocQt.command(int code) extends the isolated kit. Code 6 queues
a pause of command consumption on the Qt main thread, acknowledged via
ack(). Code 7 resumes via an atomic flag after sender removal. Return 1
on acceptance, 0 on refusal. Initially running. No VM wait on Qt. The
existing one-shot Event holds a reference until delivery, released in
the VM. No queued Event teardown guarantee. Qt owns widget trees.
No changes to the host, ChuGL or the original kit archive.

## Replay

From the checkout root run `bash ChuGUI/poc-03/linux.sh` in the same
Linux ALSA/X11 session. The standalone harness uses the host's existing
xdotool, Xlib, glibc and LeakSanitizer. Only close.cpp uses Xlib directly
to send WM_DELETE_WINDOW to the unique test PID and title. The original
CLI runs on the desktop with a quiet tone. No installation or PATH change.
The runner creates a new build directory, checks hashes, builds the
pristine kit and applies the isolated patch with zero fuzz. It runs the
corrected tests and returns nonzero on any failed gate. The initial
unbounded baseline is deliberately excluded from automatic replay.
To reproduce its language symptom without Qt, run
`src/chuck --silent --chugin-load:off ChuGUI/poc-03/repeat.ck`.

Only the interrupt case opts into POC03_SIGNAL_TEST. Its signal handler
sets a lock-free flag. The next hook performs Qt cleanup on the main
thread, restores the CLI handler and re-raises SIGINT. This assumes an
isolated CLI after initialization, no concurrent signal-handler owner and
no notification in flight. It is not a production signal policy.

The control runs 100 generations without the one-shot notification.
The paired cycles script holds the queue until Machine.remove succeeds,
checks for no premature send and verifies delivery and release. It tests
a pending request with a live receiver, not cancellation during shutdown.
LeakSanitizer runs independently of normal mallinfo2 sampling. Ignore
mallinfo2 zeroes under allocator interposition. Inspect named stacks, not
just aggregate process totals.
