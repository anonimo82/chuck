# ChuGL backend for model rendering passes

The patches apply to ChuGL revision
`9e5eceda4786520ff79f80482ecb1b53c4ae1702`. Apply them in numerical
order in a dedicated ChuGL checkout using `git am`.

The Windows UCRT64 build uses the GNU x86-64 variant of wgpu-native
v22.1.0.5. Pass the extracted `lib/libwgpu_native.a` as
`CHUGL_WEBGPU_LIBRARY` when configuring ChuGL with CMake and Ninja.
The release archive has SHA-256
`7225484625688b3c608644123191e21622aca2606b77c500076108de2364b387`.
Put the resulting `ChuGL.chug` in a dedicated chugin directory and
stage UCRT64 runtime DLLs in its `_deps` subdirectory.

- [ChuGL source revision](https://github.com/ccrma/chugl/tree/9e5eceda4786520ff79f80482ecb1b53c4ae1702)
- [wgpu-native GNU release archive](https://github.com/gfx-rs/wgpu-native/releases/download/v22.1.0.5/wgpu-windows-x86_64-gnu-release.zip)
