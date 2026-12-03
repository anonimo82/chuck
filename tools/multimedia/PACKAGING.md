# Native packages for The Great Project

The Linux, macOS and Multimedia CI workflows build packages for pull requests and pushes to main. Each workflow also supports manual dispatch and pushes of version tags such as `v1.2.3`. They upload artifacts to the run. Publishing a GitHub Release is a separate step.

| Workflow | Target | Package |
|---|---|---|
| Linux – Build & Unit Tests | Ubuntu 26.04 x64 | `.tar.gz` |
| macOS – Build & Unit Tests | macOS 15 Intel | `.tar.gz` |
| Multimedia CI | Windows x64 | `.zip` |

For a versioned release, tag a tested commit, then check those three runs for the tag. Download each platform artifact and extract its outer Actions ZIP to obtain the package and its SHA-256 file. Each package includes the revision in `BUILD.txt`. Verify the checksums and test the packages on their target systems before attaching the inner archives and their checksum files to a release.

The archives contain the ChucK CLI, compiled multimedia chugins, licenses and runtime instructions. Linux and macOS use system or Homebrew libraries. Windows includes the staged UCRT64 DLLs and uses MSYS2 for ImageMagick coders and FFmpeg. These packages target the architectures listed above.
