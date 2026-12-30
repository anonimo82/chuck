# POC-02 · Linux CLI · 2026-12-30

Supersedes RIPRESA.md for this run. Branch chugui/poc-02-linux from
c07e85d55d7df2be5ec4df39c991086f8e2dc304 (POC-04). Ratified R1
piano_PR.csv and grafo_dipendenze.csv, kit docs/APPROVALS.md and
docs/RESULTS_TEMPLATE.md. No production R4 IDs or TGP counts.

SparkyLinux 8.4 x86-64, GCC 14.2, CMake 3.31.6, Ninja 1.12.1,
ChucK 1.5.6.0-dev ALSA ABI 10.2, dynamic Qt 6.8.2 xcb, PipeWire 1.4.2.
See PROTOCOL.md for commands, fields and capture limitations. Original
preparation and raw evidence on derp-x8664 under
build/ChuGUI/poc02-linux-lDvEYYm5/ (preparation.log, build.log,
baselineNN.log, guiNN.log, pairNN.json and per-run folders with graph,
pw-top, process logs and WAV). The excluded baseline-1 stopped before
starting ChucK. The node lacked application.process.id. Matching the
owning client's pipewire.sec.pid resolved this. The measured pairs use
01–03. The kit source patch was replayed with zero fuzz and checked
byte-for-byte against the compiled source. The combined linux.sh wrapper
was syntax checked, its steps executed individually.

## Results · PENDING

Queue contract 1/1 with 1,000,000 ordered transfers. All six CLI runs
exited 0. All three GUI runs verified main-thread ownership, nonmodal
interaction, one VM Event each, bounded overflow, recovery and clean quit.
Qt logged theme/font warnings. Interaction was automated.

| Pair | Weak windows baseline / GUI | Sample jumps baseline / GUI | Recorder ERR baseline / GUI | Steady p99 / max ms | Burst max ms |
| --- | --- | --- | --- | --- | --- |
| 01 | 0 / 0 | 2 / 3 | 75 / 220 | 6.818 / 20.503 | 121.479 |
| 02 | 0 / 0 | 1 / 4 | 101 / 55 | 4.192 / 23.391 | 217.625 |
| 03 | 0 / 0 | 3 / 2 | 115 / 26 | 3.789 / 19.608 | 197.359 |

No weak windows in 18,000. Sample jumps occurred in every recording.
Both playback node and sink showed zero sampled ERR throughout. Recorder
errors confound attribution of the jumps. No conclusion on physical output
continuity, driver xruns, callback percentiles or hardware latency.
See evidence.txt for raw summaries and hashes.

The Linux measurement block is complete. Acceptance thresholds remain
unapproved. Resolve capture reliability and agree limits before claiming
audio continuity. Windows UCRT64 CLI remains untested. Keep POC-03 on hold.
