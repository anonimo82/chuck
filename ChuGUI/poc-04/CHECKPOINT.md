# POC-04 · Linux CLI · 2026-12-30

Positive preliminary autonomy result on SparkyLinux 8.4 x86-64, ChucK
1.5.6.0-dev ALSA, API 10.2, Qt 6.8.2 X11/xcb, GCC 14.2.0, CMake 3.31.6,
Ninja 1.12.1. Branch chugui/poc-04-linux from 6a1aea60. The original R1
archive and POC-01 files were unchanged. The patch affects only an isolated
build of the kit and requires a shown window for its one-shot event test.

The CLI probe listed only ChuGUI_POC.chug. The dynamic library list had
no unresolved dependencies. All 11 checks completed and the process exited
with code 0. VM type lookups printed two expected undefined-type diagnostics
for GG and RasterImage. Both requests returned -1. An unknown ID returned 0.
The same window remained visible and responsive. A programmatic Qt click
delivered one ChucK Event and the reference was released before shutdown.

See evidence.txt for the tested hashes and markers. Raw local logs under
build/ChuGUI/poc04-linux-lIxBhYDe/ include run.log, probe.log, libraries.log,
abi.log and autonomy.log. The first sandbox restriction on ALSA from POC-01
was avoided by using the authorized local X11 and ALSA session.

Windows gate PENDING. No production adapter, R4 capability, physical input
or audio performance claim. Next in R1 order is POC-02, with a separate
audio baseline and agreed thresholds before acceptance.
