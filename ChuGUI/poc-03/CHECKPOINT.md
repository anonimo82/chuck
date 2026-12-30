# POC-03 Linux CLI · FAIL · 2026-12-30

Branch chugui/poc-03-linux from 8f7d5926. Linux x86-64 SparkyLinux 8.4,
ChucK 1.5.6.0-dev ALSA ABI 10.2, Qt 6.8.2 xcb, GCC 14.2, CMake/Ninja.
R1 intact. No core, ChuGL or multimedia changes. No production R4 IDs.

## Findings

- Pristine kit reached the 100 s timeout and was killed. A traced copy
  reached generation 437 before its separate diagnostic timeout. repeat.ck
  reproduces nine iterations with a safety break instead of eight even
  without Qt. Changing only the outer test loop to for yielded the expected
  10 generations, 23 acknowledgements and normal quit.
- Native WM_DELETE_WINDOW was automated, not a physical title-bar click.
  The independent audio shred progressed to 6 s after the window was
  confirmed hidden at 4 s. This verifies logical progress only.
- Stock SIGINT exited 130 without the Qt quit marker. With the opt-in
  CLI adapter, both live objects were destroyed before host exit 130.
- 100 generations, 100 parent and 100 dialog destructions, 302 acks
  including pause and notification. Sender removed with request pending.
  Event delivered once and reference released. Sampled descriptors stayed
  at 58. Normal allocator usage rose from 11,973,504 to 11,996,784 bytes
  between samples 10 and 100. This alone cannot establish leak ownership.
- First deep sanitizer trace exceeded the first widget wait. Excluded.
  With a longer polling budget and six stack frames, both matched runs
  finished all 100 cycles, then LeakSanitizer exited 23. One 80-byte direct
  leak at Chuck_VM::create_event_buffer occurred only with notification.
  Confirmed on clean replay. Whole-process totals include unrelated stacks.
  Both controls require investigation. Runner exit 1. No PASS.

## Resume

See evidence.txt and PROPOSAL.md. Core work requires separate approval.
Keep POC-05 and dependent work blocked. Windows and miniAudicle untested.
Raw evidence on derp-x8664 in build/ChuGUI/poc03-linux-59TPUUoL
(initial failures, original.bt, trace, corrected and matched tests) and
build/ChuGUI/poc03-linux-eUHAPW9H (clean replay). Local evidence archive
.project-local/poc03-linux-8f7d5926.tar.gz. No push or PR.
