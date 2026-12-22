# Linux ALSA build and smoke tests

Run the commands below from the repository root in Bash. Use a clean source
tree for the first build, especially if you previously built another audio
backend in `src`. The script uses two parallel jobs by default. Set `JOBS`
to change this. It installs no system packages.

## Prerequisites

The following packages cover the build tested on a Debian 13 derivative.
Check the [library version requirements](README.md) with `pkg-config`.
The Full suite also needs permission to open local loopback sockets.

```bash
sudo apt install build-essential git cmake pkg-config flex bison python3 ffmpeg \
  libasound2-dev libsndfile1-dev libmagickwand-dev librsvg2-dev libcairo2-dev \
  libassimp-dev libpango1.0-dev libglib2.0-dev libavformat-dev libavcodec-dev \
  libavutil-dev libswscale-dev libswresample-dev libavdevice-dev libpng-dev \
  libjpeg-dev libwebp-dev libxml2-dev libminizip-dev zlib1g-dev libsqlite3-dev \
  libopenexr-dev libosmesa6-dev libgl-dev libx11-dev fontconfig fonts-liberation
mkdir -p "$HOME/chuck-deps"
git clone https://github.com/craigsapp/midifile.git "$HOME/chuck-deps/midifile"
git -C "$HOME/chuck-deps/midifile" checkout 138dbf0084ed0723b920b0c949f0e3ce7fcb73c4
```

Set `MIDIFILE_SOURCE_DIR` to reuse another checkout. The build compiles its
sources directly. Set `CHUCK_DEPS_PREFIX` to use a private installation
prefix other than `$HOME/.local/chuck-deps`. The script searches its
`lib/pkgconfig` and `lib` directories.

If `pkg-config --atleast-version=2.13 libxml-2.0` fails, build libxml2 locally.
Manifold 3.4 or newer enables optional solid Boolean operations. These commands
reproduce the private libraries used during validation.

```bash
prefix="${CHUCK_DEPS_PREFIX:-$HOME/.local/chuck-deps}"
deps="$HOME/chuck-deps"
git clone --depth 1 --branch v2.14.6 https://gitlab.gnome.org/GNOME/libxml2.git "$deps/libxml2"
cmake -S "$deps/libxml2" -B "$deps/libxml2-build" -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$prefix" -DCMAKE_INSTALL_LIBDIR=lib \
  -DLIBXML2_WITH_PYTHON=OFF -DLIBXML2_WITH_TESTS=OFF
cmake --build "$deps/libxml2-build" -j2
cmake --install "$deps/libxml2-build"

git clone --depth 1 --branch v3.4.0 https://github.com/elalish/manifold.git "$deps/manifold"
cmake -S "$deps/manifold" -B "$deps/manifold-build" -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$prefix" -DCMAKE_INSTALL_LIBDIR=lib \
  -DMANIFOLD_TEST=OFF -DMANIFOLD_PYBIND=OFF -DMANIFOLD_CROSS_SECTION=OFF \
  -DBUILD_SHARED_LIBS=ON
cmake --build "$deps/manifold-build" -j2
cmake --install "$deps/manifold-build"
```

## Run the suites

```bash
tools/multimedia/build-and-test-linux.sh --mode Full
```

The script builds `src/chuck`, installs modules under
`build/multimedia-linux/install/chugins`, probes them and runs Python unit
tests before the native suites. It passes options to `run_smoke_tests.py`.
Use `--mode Local` for the local manifest or `--group text-paragraph-flow
--group video-frame-graphics` for targeted diagnostics. State is kept in
`build/multimedia-linux/state.json`. Check the exit status and the final
`MULTIMEDIA SUMMARY`. A timeout in the OSC test can indicate blocked UDP
loopback traffic.

The test process uses Fontconfig to map generic Sans to Liberation Sans for
fixed-height text frames. System settings stay unchanged. For interactive use
with the same modules, run the following in a shell with the repository as
the working directory.

```bash
export LD_LIBRARY_PATH="${CHUCK_DEPS_PREFIX:-$HOME/.local/chuck-deps}/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export CHUCK_IMPORT_PATH_SYSTEM="$PWD/build/multimedia-linux/install/chugins"
src/chuck --silent --chugin-probe
```

## Optional ChuGL model checks

Use a dedicated checkout with the [repository patches](model/chugl-backend/README.md).
The first CMake configuration fetches WebGPU and Box2D. The Linux build uses
X11. Install a Vulkan driver appropriate for your system.

```bash
sudo apt install libxrandr-dev libxinerama-dev libxcursor-dev libxi-dev libv4l-dev
export CHUGL_SOURCE_DIR="$HOME/chuck-deps/chugl"
git clone https://github.com/ccrma/chugl.git "$CHUGL_SOURCE_DIR"
git -C "$CHUGL_SOURCE_DIR" checkout 9e5eceda4786520ff79f80482ecb1b53c4ae1702
git -C "$CHUGL_SOURCE_DIR" am "$PWD"/tools/multimedia/model/chugl-backend/*.patch
tools/multimedia/build-and-test-linux.sh --mode Full
```

Alternatively, leave `CHUGL_SOURCE_DIR` unset and export `CHUGL_CHUGIN_DIR`
pointing to the directory containing a compatible `ChuGL.chug`. The model
groups report each extra probe separately. A failed probe fails the suite.
The native summary excludes those extra checks.
