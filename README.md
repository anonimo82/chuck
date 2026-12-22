# The Great Project — ChucK Multimedia Extensions

**The entire repository was created by ChatGPT, and I take no credit for it.**

**A programmable multimedia framework built on ChucK.**

The Great Project extends the [ChucK strongly-timed programming language](https://chuck.stanford.edu/) beyond its traditional focus on music and sound, bringing graphics, animation, 3D models, audio, MIDI, video and text into a common programmable environment.

This repository is an independently developed fork of [the official ChucK repository](https://github.com/ccrma/chuck). It retains the original language, virtual machine and synthesis engine, while introducing optional multimedia extensions through native Chugins (ChucK plugins) and reusable ChucK classes.

The goal is to make multimedia creation, editing, analysis, conversion and automation accessible directly from code, combining procedural workflows with ChucK's precise timing and concurrent programming model.

## Video demonstrations

**[Watch the multimedia feature demonstrations on YouTube](https://youtube.com/playlist?list=PLDuZBvzC4uRs&si=SqgNKlgE9TTvm8EU)**

A dedicated YouTube playlist is available with visual demonstrations of the project's features and examples of their output. Explore the videos to see the multimedia capabilities in action and discover how programmable media workflows can be created with ChucK.

The introductory videos give a visual overview. For runnable examples and step-by-step lessons, see the [multimedia examples](examples/TheGreatProject) and the [GameDev tutorials](examples/GameDev).

## Project vision

Rather than introducing a collection of separate graphical applications, The Great Project aims to provide scriptable, composable multimedia building blocks. Media objects can be created, manipulated, combined and automated programmatically, without requiring an interactive editor for each operation.

Potential applications include:

- Generative art and procedural graphics.
- Algorithmic animation and audiovisual compositions.
- Programmatic image, audio and video editing.
- Procedural 3D modeling and scene manipulation.
- Algorithmic composition, MIDI sequencing and symbolic music processing.
- Automated document layout and text rendering.
- Multimedia conversion pipelines and creative coding tools.
- Interactive installations, live coding, research and education.

The project's community introduction draws on GIMP, Glaxnimate, Blender, Audacity, Ardour, Kdenlive, Scribus, SQLite and MusicXML. With ChatGPT's help, the project selected workflows that fit a programming language and exposed them through Chugins for real-time use where practical and for offline rendering. The extensions also aim to expand the multimedia workflows available alongside ChuGL and improve audio processing and music workflows in ChucK. [Project introduction](https://github.com/ccrma/chuck/issues/559#issuecomment-7718593284)

The extensions complement those applications through interchange formats such as PNG, glTF and Collada. They retain metadata such as EXIF and ID3 for applicable formats. Native project formats such as GIMP's XCF and Blender's BLEND are outside the project's scope. JSON serialization for media is a direction for future development. [Project introduction](https://github.com/ccrma/chuck/issues/559#issuecomment-7718593284)

## Multimedia scope

The framework is organized around seven media types and eight functional processes.

| Media type | Representative capabilities |
| --- | --- |
| Raster graphics | Pixel buffers, procedural images, layers, masks, selections, filters, color processing and compositing. |
| Vector graphics | SVG, geometric primitives, paths, transformations, compositions, animation and rasterization. |
| 3D graphics | Model import/export, mesh creation and editing, scene hierarchies, materials and animation. |
| Waveform audio | Sample buffers, waveform generation, editing, mixing, effects, dynamics and signal analysis. |
| MIDI | MIDI file I/O, event editing, sequencing and audio/MIDI timeline workflows. |
| Video | Decoding, encoding, frame processing, trimming, concatenation, transitions, capture and audiovisual synchronization. |
| Text | Unicode text, styles, document layout, pagination, linked frames, rendering and interchange. |

The eight functional processes are:

| Process | Purpose |
| --- | --- |
| Synthesis | Generate media procedurally. |
| Manipulation | Edit and transform existing media. |
| Input | Read and import media from supported sources. |
| Output | Save, export or reproduce media. |
| Capture | Acquire media from supported live sources and devices. |
| Conversion | Transform media between formats or media types. |
| Transport | Exchange multimedia data through supported transport mechanisms. |
| Automation | Drive media parameters and workflows programmatically over time. |

These categories describe the architectural scope, not a claim that every possible combination is implemented or supported. Consult the module documentation for exact capabilities and restrictions.

## Native multimedia modules

The optional unified CMake build includes the following Chugins. Follow the links for API documentation and examples.

| Module | Purpose |
| --- | --- |
| [RasterIO](tools/multimedia/raster/README.md) | Raster image creation, processing, compositing and file I/O. |
| [VectorIO](tools/multimedia/vector/README.md) | Vector graphics, SVG, paths, compositions and animation. |
| [ModelIO](tools/multimedia/model/README.md) | 3D models, meshes, scene data and model interchange. |
| [AudioIO](tools/multimedia/audio/README.md) | Waveform audio buffers, processing and file I/O. |
| [MidiFileIO](tools/multimedia/midi/README.md) | MIDI sequences, file I/O and multimedia timeline adapters. |
| [VideoIO](tools/multimedia/video/README.md) | Video processing, encoding, decoding and audiovisual workflows. |
| [TextIO](tools/multimedia/text/README.md) | Procedural text, typography, layout and rendering. |
| [SubtitleIO](tools/multimedia/subtitle/README.md) | Subtitle tracks and SRT/WebVTT interchange. |
| [KeyframeIO](tools/multimedia/keyframe/README.md) | Keyframes, interpolation and parameter automation. |
| [MediaTransport](tools/multimedia/transport/README.md) | Multimedia packet framing and supported data transport. |
| [MediaGeometry](tools/multimedia/geometry/README.md) | Shared geometric operations, transformations, guides and grids. |
| [MediaAnalysis](tools/multimedia/analysis/README.md) | Shared numerical analysis, statistics and color utilities. |
| [MusicXMLIO](tools/multimedia/music/README.md) | MusicXML and compressed MusicXML interchange, with symbolic score classes. |
| [SQLiteIO](tools/multimedia/sqlite/README.md) | Optional SQLite database access. |

The modules complement the existing ChucK audio engine and [ChuGL](https://github.com/ccrma/chugl) graphics ecosystem. Supported bridges and media buffers enable interoperability without requiring every workflow to use temporary files.

## Examples

### Process a raster image

```chuck
@import "RasterIO";

RasterImage image;
if(image.load("input.png")) {
    0.5 => image.opacity;
    1.2 => image.red;
    <<< image.save("output.png") >>>;
}
```

### Transform and render vector graphics

```chuck
@import "VectorIO";

VectorImage image;
if(image.load("input.svg")) {
    1.5 => image.scaleX;
    1.5 => image.scaleY;
    30.0 => image.rotation;
    <<< image.render("output.png", 1280, 720) >>>;
}
```

### Automate a parameter using keyframes

```chuck
@import "KeyframeIO";

KeyframeCurve curve;
curve.add(0.0, 0.0, "linear");
curve.add(2.0, 1.0, "smooth");

now => time start;
repeat(120) {
    <<< curve.valueAt((now - start) / second) >>>;
    (second / 60) => now;
}
```

Examples require the relevant Chugins to be built, installed and discoverable by a compatible ChucK executable. Use fresh output filenames for the file-writing examples.

## Getting started

Clone this fork rather than the upstream repository to obtain the multimedia extensions:

```sh
git clone https://github.com/anonimo82/chuck.git
cd chuck
```

A compatible ChucK host is required. Official ChucK distributions are available from the [release page](https://chuck.stanford.edu/release/). Installing official ChucK alone does not install this fork's multimedia Chugins.

### Windows x64

Windows with MSYS2 UCRT64 is the primary local validation environment. The repository provides PowerShell scripts for dependency setup, compilation, installation and smoke testing.

Review the scripts before running them from the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File tools/multimedia/setup-windows.ps1
powershell -ExecutionPolicy Bypass -File tools/multimedia/build-and-test.ps1 -Mode Full
```

If the ChucK executable is not discovered automatically, specify it explicitly:

```powershell
powershell -ExecutionPolicy Bypass -File tools/multimedia/build-and-test.ps1 -Mode Full -ChuckExe "C:\Program Files\ChucK\chuck.exe"
```

The build script configures CMake and Ninja, builds the modules, stages runtime libraries, probes the Chugins and executes the selected tests.

Installed Chugins are placed under `build/multimedia-windows/install/chugins`. Run a compatible ChucK executable with `--chugin-path` pointing to that directory, for example:

```powershell
chuck --chugin-path:build/multimedia-windows/install/chugins example.ck
```

Ensure the required runtime DLLs are discoverable and use matching architectures and compatible Chugin APIs.

### Linux and macOS

On Linux, follow the [ALSA build and test guide](tools/multimedia/LINUX-TEST.md) to build the VM and native modules, optionally enable ChuGL and run the Full suite.

```bash
tools/multimedia/build-and-test-linux.sh --mode Full
```

The repository also provides a unified CMake build for native multimedia modules on Linux and macOS. Install the required development libraries and obtain a checkout of [midifile](https://github.com/craigsapp/midifile).

```sh
cmake -S tools/multimedia -B build/multimedia \
  -DMIDIFILE_SOURCE_DIR=/absolute/path/to/midifile
cmake --build build/multimedia
cmake --install build/multimedia --prefix build/multimedia-install
```

The installed modules are located in the `chugins` subdirectory of the installation prefix. Linux and macOS build support should not be confused with equivalent runtime validation on those platforms.

### Dependencies

The unified multimedia build uses C++17, CMake 3.20 or newer, pkg-config and several established open-source libraries, including ImageMagick (MagickWand), librsvg, Cairo, Assimp, libsndfile, PangoCairo, GLib, FFmpeg, libpng, libjpeg, libwebp, zlib, libxml2, MiniZip and midifile.

Optional features depend on additional libraries or platform backends, including SQLite and Manifold. Python 3 and the FFmpeg command-line executable are used by the smoke tests.

See the [multimedia build documentation](tools/multimedia/README.md) for detailed requirements.

### Offline conversion utility

A separate Python utility provides offline format conversion using installed external command-line backends. It does not require the native Chugins.

```sh
python tools/multimedia/mediaio.py input.jpg output.png
python tools/multimedia/mediaio.py input.mp3 output.wav
python tools/multimedia/mediaio.py input.svg output.png
```

Backend executables and supported codecs must be available locally.

## Development and validation

This project is under active development. Validation is performed locally using the versioned test manifests and Python smoke-test runner.

```powershell
# Validate the current development cycle
powershell -ExecutionPolicy Bypass -File tools/multimedia/build-and-test.ps1 -Mode Local

# Run the complete registered smoke-test selection
powershell -ExecutionPolicy Bypass -File tools/multimedia/build-and-test.ps1 -Mode Full
```

The runner reports expected checks, passed and failed checks, missing or unreported checks, completed suites and overall status. Test counts evolve with the repository; smoke-test results are not exhaustive guarantees of format compatibility, security, performance or portability.

Many multimedia operations are synchronous and may allocate memory, perform file I/O or block. ChucK's strongly-timed execution model does not make these operations hard-real-time safe. Keep blocking operations away from timing-critical audio processing.

Actual file-format, codec, capture and exporter support depends on the platform and installed libraries. Format conversions may lose information; refer to the module-specific documentation. Use trusted media inputs.

## Repository structure

```text
chuck/
├── src/                  # ChucK core and host implementations
├── examples/             # ChucK examples
└── tools/
    └── multimedia/
        ├── raster/       # Raster graphics
        ├── vector/       # Vector graphics
        ├── model/        # 3D models
        ├── audio/        # Waveform audio
        ├── midi/         # MIDI and timeline workflows
        ├── video/        # Video and audiovisual processing
        ├── text/         # Text and document processing
        ├── subtitle/     # Subtitle processing
        ├── music/        # Symbolic music and MusicXML
        ├── capture/      # Capture support
        ├── transport/    # Multimedia transport
        ├── geometry/     # Shared geometry
        ├── analysis/     # Shared analysis
        ├── keyframe/     # Automation and interpolation
        └── sqlite/       # Optional database access
```

## Documentation and resources

- [Multimedia documentation and build instructions](tools/multimedia/README.md)
- [Multimedia roadmap and development history](tools/multimedia/ROADMAP.md)
- [Portability notes](tools/multimedia/PORTABILITY.md)
- [Windows validation history](tools/multimedia/WINDOWS-TEST.md)
- [Original ChucK website and documentation](https://chuck.stanford.edu/)
- [Original ChucK installation notes](INSTALL) and [quickstart](QUICKSTART)
- [YouTube feature demonstrations](https://youtube.com/playlist?list=PLDuZBvzC4uRs&si=SqgNKlgE9TTvm8EU)

## Contributing

Bug reports, reproducible examples and pull requests concerning the multimedia extensions can be submitted through this fork's [issues](https://github.com/anonimo82/chuck/issues) and [pull requests](https://github.com/anonimo82/chuck/pulls).

When reporting a problem, include the repository revision, operating system, ChucK version, relevant dependency versions, a minimal reproducer and any available test output. New functionality should include appropriate documentation and regression tests.

For upstream language development and the broader ChucK ecosystem, see [ccrma/chuck](https://github.com/ccrma/chuck), [Chugins](https://github.com/ccrma/chugins), [ChuGL](https://github.com/ccrma/chugl) and [WebChucK](https://github.com/ccrma/webchuck).

The upstream discussion asks about two possible additions to ChucK and miniAudicle.

- A standalone compiler for ChucK programs, with bytecode compilation as one possible approach.
- Context-aware completion in miniAudicle based on the source being edited and the Chugins in use.

Feedback on these ideas and contributions to The Great Project are welcome. [Upstream discussion](https://github.com/ccrma/chuck/issues/559)

## License and acknowledgments

The original ChucK source code is dual-licensed under the [MIT License](LICENSE.MIT) and the [GNU General Public License](LICENSE.GPL), version 2 or later. Consult the applicable source notices and third-party library licenses when using or redistributing the multimedia extensions.

ChucK was originally created by Ge Wang and Perry R. Cook at Princeton University and has been developed by a worldwide community of researchers, artists and programmers. This independent fork builds on their work and the contributions of the ChucK and ChuGL communities.

See [AUTHORS](AUTHORS), [DEVELOPERS](DEVELOPERS) and [THANKS](THANKS) for upstream credits. The multimedia modules also rely on the work of the maintainers and contributors of their open-source dependencies.

---

**Create with code. Explore multimedia through time.**

[Watch the demonstrations on YouTube](https://youtube.com/playlist?list=PLDuZBvzC4uRs&si=SqgNKlgE9TTvm8EU)
