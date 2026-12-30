# POC-03 · decision required before changing ChucK

## Evidence at 8f7d5926

The kit's poc_event_once obtains a private SPSC buffer, retains an Event
and queues the notification. After confirmed delivery, poc_release_event
releases the Event reference. Buffer ownership is separate. LeakSanitizer
reports an 80-byte direct allocation from Chuck_VM::create_event_buffer()
in the Event run. The same 100 widget/dialog cycles without notification
show no such stack. Process-wide leaks also occur in the control.

- src/core/chuck_dl.h:990–992 exposes creation and queueing in ABI 10.2.
  src/core/chuck_dl.cpp:1634–1647 forwards both operations.
- src/core/chuck_vm.cpp:780–815 registers auxiliary buffers and implements
  destruction and detachment. Shutdown at 433–448 deletes the default
  event buffer. The list stores pointers. VM shutdown callbacks occur at 496.
- Existing core clients already implement ownership, e.g. chuck_io.cpp:5290,
  hidio_sdl.cpp:677 and ulib_opsc.cpp:210–223. Blindly deleting all entries
  risks conflicts. A null queue target uses the non-thread-safe default.

## Recommended experiment, not applied

Request separate authorization for a dedicated core branch. Investigate
tracking only buffers allocated through the chugin-facing factory, keeping
the public ABI unchanged. Establish a teardown point after producer stop
and VM consumption cease, before ownership records disappear. Reuse
destroy_event_buffer, remove tracking on explicit destruction or detachment,
and verify lifecycle ordering before implementing. One buffer per active
producer/VM, never per click. Shutdown-only reclamation does not bound
repeated producer creation during a long-lived VM. If early disposal needs
a public API, submit a separate ABI decision.

Compare pristine and corrected CLI builds with the same matched tests.
Require disappearance of the identified stack, investigate other differential
leaks, test repeated VM lifetimes, failed enqueue, cancellation before delivery,
sender/receiver removal, SIGINT, races and existing MIDI/HID/OSC ownership.
Never destroy a buffer still in use or release an Event still queued.

The repeat/early-return reproducer is independent. Keep the explicit for
loop in the test. The SIGINT adapter is a single-process experiment only.
Any host-wide signal or interpreter change needs a separate decision.
