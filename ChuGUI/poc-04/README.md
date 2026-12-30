# POC-04 · Linux CLI autonomy

Prerequisite: Linux POC-01 at 6a1aea60. No production R4 IDs are
assigned to this gate. These are isolated test hooks, not public ChuGUI APIs.
Apply the patch only to a fresh, checksum-verified R1 kit. Run
`bash ChuGUI/poc-04/linux.sh` from the checkout with X11 and ALSA available.

- `PocQt.requestAdapter(int id)` is a synchronous VM-side preflight.
  IDs 1 and 2 require GG and RasterImage respectively. No defaults, units,
  owned objects, GUI calls or events. Return -1 for a missing provider,
  -2 for a present provider without an implemented bridge and 0 for an
  unknown ID. Never load a provider or start a fallback. Only absence and
  invalid requests are tested here.
- The existing one-shot `eventOnce(Event)` test now requires a shown window.
  The main thread clicks its actual QPushButton programmatically. The
  clicked handler queues the retained Event to the VM once. The receiver
  observes delivery before releasing the reference. No GUI waits on the VM.
  A missing button or failed delivery fails the test. The five-second
  simulated-time checks and process timeout bound the probe.
- See autonomy.ck for the executable example and assertions. This does
  not test physical input, audio continuity, lifecycle stress, or optional
  adapters in the presence of their providers.
