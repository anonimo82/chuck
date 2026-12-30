# POC-02 · Linux CLI retest · 2026-12-30

Supersedes the pending Linux decision in CHECKPOINT.md. Run on
derp-x8664 at a54a6e30, same kit, VM, chugin hashes, hardware and
automated stress protocol. LIMITS.md records approval before retesting.
No changes to the CLI, chugin, Qt workload, ALSA playback or system settings.

## Why the measurement changed

The earlier pw-record runs had recorder ERR and jumps. One probe stopped
before ChucK launch due to a path error. After correcting that path,
requesting 256 frames and node.async=false still produced 55 recorder
ERR (baseline-p2), excluded. These observations cannot isolate a single
cause or establish a fault at the physical output.

For j1–j3 an independent local instrument used the installed PipeWire
JACK interface via pw-jack, at 48 kHz, 256 requested frames. Only the
two verified ChucK output ports feed its FL/FR inputs. It stores PCM16
in preallocated memory and writes it after deactivation. Callback xrun
counts supplement pw-top. The logger and storage path both changed.
ChucK remains on ALSA. The original CLI input caveat in PROTOCOL.md applies.

The unchanged R1 analyzer uses seconds 5–35. accept.py also compares
every stereo sample with its counterpart 1200 frames later in that
window (11 cycles), checks the adjacent-step limit and audits the logged
counters. This does not detect loss of an exact period of an otherwise
identical waveform. pw-top is sampled. No hardware loopback, physical
latency, display timing, manual interaction or VM callback profile claimed.
Recovery uses the longest submission-to-widget completion in the burst,
followed by the existing queue drain and acknowledgement checks.

## Linux CLI PASS · three valid pairs

| Pair | Steady p95 ms | p99 ms | max ms | Burst max ms |
| --- | ---: | ---: | ---: | ---: |
| j1 | 3.086 | 9.984 | 20.148 | 216.789 |
| j2 | 2.828 | 8.080 | 20.053 | 180.747 |
| j3 | 3.235 | 12.435 | 26.190 | 216.902 |

Six successful exits, zero observed ERR on all three nodes, zero tap
xruns, zero weak windows out of 18,000, zero detected discontinuities.
All accepted commands accounted for, 3/3 one-shot events delivered,
no hangs or crashes. Queue contract confirmed, one million FIFO transfers.
R1 JSON reproduced byte-for-byte from all six WAVs. See retest.txt.

Run python3 "$repo/ChuGUI/poc-02/accept.py" from the existing
build/ChuGUI/poc02-linux-lDvEYYm5 directory with repo set to the absolute
checkout. Raw logs, WAVs and the standalone measurement tool are archived
locally under .project-local/chugui-linux-poc02-a54a6e30/ outside Git.
From this checkout root, bash .project-local/chugui-linux-poc02-a54a6e30/replay.sh
repeats the procedure in a fresh directory. The wrapper was syntax checked,
the original steps were run separately. No change to project dependencies.
The original linux.sh still uses pw-record for historical comparison.

Windows UCRT64 primary gate remains pending. No POC-03, push, PR or
changes to the ratified plan, ChucK, ChuGL or multimedia registers.
