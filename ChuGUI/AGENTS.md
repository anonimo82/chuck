# Repository Guidelines

## Project Structure

This directory contains the ratified ChuGUI R1 plan. Application sources, tests, and assets have no checked-out directories here. The target repository is `anonimo82/chuck`.

Read `ChuGUI_checkpoint_finale_progettazione_R1.md` for ratification and the two DED-085 clarifications. Inside `ChuGUI_PLAN_R1.zip`, start with `CONSEGNA_CODEX.md` and follow its reading order. Use `piano_PR.csv` to identify work, `grafo_dipendenze.csv` to check prerequisites, and `matrice_atomica_R4.csv` to trace individual capabilities. Preserve historical documents and record revisions separately.

## Development Commands

Run these checks from the directory containing this guide.

- `sha256sum -c SHA256SUMS.txt` verifies the plan and checkpoint.
- `unzip -t ChuGUI_PLAN_R1.zip` checks archive integrity.
- `unzip -p ChuGUI_PLAN_R1.zip '*/CONSEGNA_CODEX.md'` displays the handoff instructions without extracting files.

This directory has no application build or launch command. Before implementation, report the target checkout, branch, Git status, ChucK version and ABI, and Windows UCRT64 x64 environment. Verify CMake, Ninja, and dynamic Qt 6 paths without changing the global PATH.

## API and Coding Conventions

Follow `SPECIFICHE_API_TEST.md`. Before coding, document each R4 ID’s signatures, units, defaults, ownership, threading, errors, events, tests, and example. Keep Qt classes private. Never block the VM or audio thread waiting for the GUI. Follow surrounding source formatting in the target checkout.

## Testing Guidelines

After operational authorization, inspect scripts in `fonti/ChuGUI_POC_R1.zip` before running them. Run isolated proofs of concept in order — 01, 04, 02, 03, 05, 06, 08, 09. POC-07 is inapplicable.

Save logs by platform and host. Linux SPSC results cannot certify Windows POC-02. Stop dependent work when a blocking gate fails and report the evidence.

## Commits and Pull Requests

Git history is unavailable here. As a suggested convention, prefix commit subjects with the logical ID, such as `POC-01: Record toolchain checks`. Preserve IDs throughout review. Include prerequisites, API decisions, test results, log references, and a checkpoint in each PR.

Obtain explicit authorization before overwriting files, opening PRs, or modifying ChucK core or ChuGL.
