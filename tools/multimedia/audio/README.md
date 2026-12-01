# AudioIO (experimental)
Optional native Chugin using system libsndfile >= 1.2.0; no changes to the VM or built-in audio classes. Requires C++17, pkg-config and libsndfile development headers. Linux: libsndfile1-dev (check version); macOS: brew install libsndfile pkg-config. Run make here. Windows build not yet provided.

API:
- AudioIO.sampleRate(path): Hz, or -1 on error.
- AudioIO.channels(path): channel count, or -1 on error.
- AudioIO.seconds(path): duration in seconds, or -1 on error.
- AudioIO.convert(source, destination): 1 on success, 0 on failure.

Input uses libsndfile's format detection. Output extensions: WAV, AIF/AIFF, AU/SND, FLAC (24-bit PCM), OGG (Vorbis), OPUS, MP3. Codec support depends on the installed library build; channel and sample-rate restrictions apply. No resampling or channel mixing is performed; unsupported combinations fail. Opus may involve internal codec resampling. Conversion does not preserve metadata or guarantee lossless results, especially for lossy encoders or floating-point inputs converted to PCM. Existing output files are not overwritten. Operations are synchronous and not suitable for real-time processing. Build and runtime validation pending.

## Persistent AudioBuffer

The Audio Wave adapters operate on in-memory projects at a shared sample
rate. `AudioWaveProject.create` resets a project and `addTrack` creates a
mono or stereo track with a numeric group. `duplicate` copies the clips
and raw samples independently. Tracks use zero-based frame positions
and support splitting, joining contiguous clips with matching format
and controls, interval selection, relative alignment and distribution.

`AudioWaveClip.setRange` copies raw samples and preserves their controls.
`AudioWaveEdit` splices interleaved samples, extracts or duplicates a
range, and inserts, replaces or shortens silence. A silent frame must
meet the threshold in every channel. Buffer edits retain a nonempty
result. `AudioWaveChannels` separates and merges mono channels and
reorders existing channels by index. `AudioWaveSamples` interpolates raw
samples and selects FFT bin indices by frequency.

`AudioWaveMix.render` sums clips at their timeline offsets into a mono
or stereo buffer that can be saved with `AudioBuffer.save`.
`AudioWaveMix.envelope` samples a `KeyframeCurve` at each frame.
`AudioWaveGenerator` renders offline tones, amplitude and frequency
sweeps, seeded noise, DTMF, rhythmic samples and clicks, plucked strings,
and drums. Override `sample(frame, rate)` for a custom generator.
The triangle, square and saw use direct waveforms.

`AudioWaveLevels` applies linear or dB gain, polarity inversion,
peak normalization, DC removal and independent channel normalization.
Its RMS and integrated LUFS measurements use the processed samples.
Integrated LUFS uses ITU-R BS.1770 K weighting and dual gating for mono
or stereo at 48 kHz with at least 400 ms of audio. Other sample rates
can be resampled before measurement. Loudness normalization rejects
gain that would clip.

`AudioWaveDynamics` provides linked-channel compression, sample-peak
limiting, gating and ducking. Thresholds, knee, makeup and attenuation use
dB. Attack and release use seconds. The limiter enforces a sample-peak
ceiling with immediate attack, and the ducking buffer must match the
source rate and frame count.

`AudioWaveEqualizer` builds magnitude responses for Butterworth and
Chebyshev I/II filters, graphic and parametric EQ, and shelving.
`curveResponse` and `importResponse` accept reusable `KeyframeCurve`
responses in Hz and dB. `AudioBuffer.applyFrequencyResponse` takes
linear gains from DC to Nyquist. It uses windowed overlap-add FFT
processing for offline edits. `exportNoiseProfile` measures average
bin power over a noise-only interval, and `reduceNoise` applies
spectral subtraction with configurable sensitivity, attenuation and
bin smoothing. Reuse profiles at the same sample rate and FFT size.

`AudioWaveRepair.declick` interpolates short excursions bracketed by
similar neighbors. `interpolate` repairs an explicitly selected
interior range using its surrounding samples.

`AudioWaveRestoration.clipping` lists frames at or above the absolute
threshold in any channel. `repairClipping` estimates short saturated
runs with cubic interpolation and scales the buffer if the estimate
needs headroom. It requires two usable samples on each side.
`notch` removes a selected frequency and optional harmonics.
`deEss` uses a linked level detector to attenuate a selected band.

`AudioBuffer.timePitch(tempoStart, tempoEnd, pitchStart, pitchEnd)`
changes tempo and pitch independently with overlapping grains and
channel-linked waveform alignment. Factors range from 0.5 to 2.0 and
interpolate over the output timeline. The sample rate is retained.
The method is an offline approximation. Transients can smear and
large pitch shifts may alias. Use `changeSpeed` to couple speed and pitch.
`AudioWaveTime.repeatBuffer` repeats raw samples and `fade` provides
linear, smoothstep and equal-power curves over a selected range.

`AudioWaveCrossfade` renders overlapping clips or tracks with linear or
equal-power gains. `AudioWaveEffects` provides multitap delay with
feedback, comb reverb with pre-delay and damping, waveshaping, tremolo,
phaser and wah. `AudioWaveVocoder` transfers band envelopes from a mono
control buffer to a mono carrier with matching rate and length.

`AudioBuffer.analyzeSpectrum` analyzes one selected channel and a
power-of-two frame window. Modes 0 and 1 return one-sided amplitude
and power. Modes 2 and 3 return normalized linear autocorrelation and
the real cepstrum. `AudioWaveAnalysis` provides sample statistics, RMS
contrast between selected voice and noise intervals, RMS-rise attack
events, a median-interval beat estimate and active or silent regions.

`AudioWaveExport` saves sample ranges, marker frame numbers, interval
pairs, and numeric tables as TSV. The exporter refuses an existing path.
`AudioWaveSpectral.map` produces time-frequency amplitudes with linear
or logarithmic frequency sampling. Window modes are sine, Hann, and
rectangular. `AudioWaveSpectral.edit` applies linear gains to selected
time-frequency regions, with 50% or 75% overlap. It retains FFT phase
and reconstructs with normalized overlap-add. Region edges are resolved
at the chosen window and hop sizes.

`AudioWaveRecording.capture` accepts one to eight routed ChucK sources,
such as selected `adc.chan()` inputs. It supports scheduled start,
peak triggering with a bounded wait, and an exact frame count.
The host sets the device and sample rate. `latency` measures a captured
calibration pulse and `overdub` aligns the take by the measured offset.
`audio_capture.py devices` lists the host's available inputs.
`audio_capture.py record TAKE.wav --device N --channel 0 --frames N`
selects an input for that take. Supply the chugin directory through
`CHUGIN_DIR` or `--chugins`. Repeat `--channel` to route additional
inputs in a specified order. Each take uses a dedicated ChucK process,
so changing devices takes effect between takes.
`AudioWavePlayback.play` routes a selected interval, channel or channel
set at adjustable speed and repeat count. WAV, AIFF and AU use the
existing AudioBuffer file APIs.

`audio_file.py probe SOURCE` reports stream and file metadata as JSON.
`audio_file.py export SOURCE DESTINATION [DESTINATION ...]` uses the
installed FFmpeg tools for FLAC, MP3, Vorbis, Opus, AAC, M4A and WMA in
addition to PCM formats. Use `--start`, `--end` and `--rate` for interval
exports and resampling. PCM outputs accept `--bits 16|24|32` and
`--dither` selects triangular dither for 16- or 24-bit exports. The
Python `export` API also supports distinct settings per destination.
Outputs are staged and published only to new paths.

`--tag FIELD=VALUE` updates file metadata where the codec container
supports it. Use an empty value to remove a tag. M4A supports named
chapter intervals via `--chapters FILE`, which accepts JSON triples of
start and end seconds plus a title. An empty chapter list removes them.

`AudioWaveChain` holds ordered effect instances in memory, with bypass
and reordering. Rendering uses an independent copy and publishes the
result only after every enabled stage succeeds. `AudioBuffer.copyFrom`
copies raw samples and controls in memory. `saveBackup` writes raw
samples as 64-bit floating-point WAV to a new path. Load that file to
recover the samples, channels and sample rate.

```chuck
@import "AudioIO";
AudioBuffer audio;
if(audio.load("input.wav")) {
    0.5 => audio.gain;
    -0.25 => audio.balance;
    <<< audio.valueAt(0,0) >>>;
    audio.save("output.wav");
}
```

Each object holds independent interleaved double samples, up to 32 Mi samples (256 MiB), 1–8 channels, 1–384000 Hz. load replaces data and resets controls only on success. loaded(), frames(), channels(), sampleRate(), seconds(), clear(), reset(), save(path) are available. gain() [0,16], default 1; balance() [-1,1], default 0, attenuates the opposite stereo channel linearly (no effect on non-stereo). Setters accept ordinary numerical values and reject invalid inputs with NaN, preserving prior settings. sampleAt(frame,channel) returns the stored sample; valueAt returns gain/balance-adjusted sample clipped to [-1,1]. setSample(frame,channel,value) changes the stored sample in [-1,1]; indices are zero-based. Invalid sample reads return NaN, invalid writes return 0. save processes current controls without altering the stored samples, preserves sample rate/channel count, and uses exclusive creation. Output formats match AudioIO.convert; lossy encoders may vary. No UGen playback, resampling or streaming yet. File operations and allocation are offline; no hard real-time guarantee. KeyframeCurve can drive controls without any dependency. 34 new smoke checks plus independent PCM comparisons await execution.

## In-memory audio editing

AudioBuffer.crop(firstFrame,frameCount) keeps a nonempty range; remove(firstFrame,frameCount) deletes a range without leaving an empty buffer. appendSamples(float[]) concatenates interleaved PCM at the existing rate and channel count. reverse() reverses frame order, preserving channels. peak() returns maximum absolute raw sample. normalize(target) sets raw peak to [0,1], leaving silence unchanged. fade(firstFrame,frameCount,fromGain,toGain) applies an inclusive linear envelope over at least two frames, gains in [0,1]. mixSamples(firstFrame,float[],mixGain) adds samples with gain [0,16] and clamps to [-1,1]. readSamples(firstFrame,float[]) exports processed samples to a preallocated array. No resampling or channel conversion. Edits preserve gain/balance and the existing 32 Mi sample limit. Synchronous offline operations; no new dependencies. 41 new checks await Windows testing.

## Offline DSP

resample(sampleRate) changes the rate and rounds the frame count to preserve duration approximately. changeSpeed(factor) retains the sample rate and changes both pitch and duration; factor 0.0625–16. Both use normalized Hann-windowed sinc interpolation with reduced cutoff on downsampling and constant endpoint extension. Ratio limited to 1/16–16; existing sample limits and a one-billion tap/channel operation bound apply. convertChannels(1 or 2) averages stereo to mono or duplicates mono to stereo, rejects multichannel sources. lowPass(frequency) and highPass(frequency) use complementary first-order exponential filters with independent zero-initialized channel state; frequency must be positive and below Nyquist. These are simple filters, not exact digital -3 dB cutoff designs. Processing edits raw samples, preserves gain/balance, clips resampling/filter overshoots, and is transactional. No pitch-preserving time stretch, no realtime guarantee, no new dependencies. 50 new checks await Windows compilation/testing.

## Audio-to-raster visualization

exportWaveform(channel,width,height,int[] pixels) exports an opaque grayscale min/max envelope, one column per time bucket, white waveform on black. Positive amplitudes are at the top. When width exceeds frame count, samples repeat. exportSpectrogram(channel,width,fftSize,floorDb,int[] pixels) outputs width by fftSize/2+1 pixels, linear frequency with DC at bottom and Nyquist at top; time centers are uniformly spaced over the clip. Uses radix-2 FFT, symmetric Hann window, zero padding, coherent-gain-corrected one-sided amplitude and grayscale dBFS mapping from floorDb to 0 dBFS. FFT sizes 32–4096 powers of two; floor -160 to -10 dB. Both use current gain/balance and a selected zero-based channel, straight row-major RGBA8, exact preallocated array size, dimensions <=4096 and <=4194304 pixels. FFT work limited to width*fftSize <=8388608. Failures leave arrays unchanged; audio data is not modified. No additional dependency or realtime guarantee. RasterImage.importPixels can consume these arrays directly. Native validation pending.

## Audio-to-vector waveform

exportEnvelope(channel,count,float[] bounds) writes count interleaved minimum/maximum amplitude pairs, using the same time buckets and gain/balance as exportWaveform. Count 1–4096; exact preallocated size 2*count. Repeats samples when count exceeds frames. Failure leaves output unchanged. Pass bounds to VectorImage.importWaveform; no cross-Chugin native dependency.

## Monophonic pitch detection

detectPitches(channel,blockFrames,rmsGate,confidence,int[] pitches) analyzes nonoverlapping complete blocks using current gain/balance, DC removal, RMS gate and normalized autocorrelation. First local peak above confidence is refined by parabolic interpolation and rounded to nearest MIDI pitch. Unvoiced blocks are -1. Exact output length floor(frames/blockFrames), 1–100000 blocks; block size 256–16384, sample rate 8000–96000, gate (0,1], confidence [0.5,1]. Nominal frequency range 65–2000 Hz, constrained by block length; work capped at 200 million sample-lag comparisons (plus one boundary lag). Invalid input preserves output. No polyphonic transcription, onset refinement, trailing partial blocks or guaranteed accuracy on complex sounds. Compatible with MidiSequence.importPitches. Native validation pending.

## Animated waveform video

The overload exportWaveform(channel,firstFrame,frameCount,width,height,int[] pixels) renders a selected nonempty in-bounds audio range with the same min/max waveform algorithm and processed samples as the existing whole-buffer method. Opaque white waveform on black RGBA8, dimensions 1–4096 and at most 4194304 pixels, exact output length width*height*4. Invalid inputs preserve output. Use VideoWriter.openAV, nextAudioFrames, AudioBuffer.readSamples and appendAV for synchronized lossless MKV video with PCM audio. The example waveform_video.ck uses 25 fps and rounds the last video frame upward, padding its audio with silence. Supports mono/stereo audio at 8000–96000 Hz. No new dependencies; native validation pending.

## Audio-to-3D heightmaps

exportSpectralHeightmap(channel,width,fftSize,floorDb,float[] heights) shares the Hann-window FFT analysis of exportSpectrogram and outputs unquantized normalized dB levels, highest frequency at top, DC at bottom, time left to right. Width 2–512, FFT power of two 32–512, height fftSize/2+1, floor -160 to -10 dB, exact array length width*height. exportWaveformHeightmap(channel,width,float[] heights) exports two rows: normalized maximum and minimum per time bin, (sample+1)/2, width 2–512, array length 2*width. Both honor processed samples and preserve output on invalid input. Pass to Model3D.createHeightmap for triangulated surfaces. These are signal visualizations, not physical acoustic geometry. Example spectral_surface.ck. No new dependencies. Native validation pending.

### Path alignment and programme metering

`AudioPathAlignment.connect(sources, sinks, latencies)` adds delays in
samples to align the paths to the largest supplied latency. Use
`AudioWaveRecording.latency` and `overdub` to measure a recorded trigger
and compensate the take's offset.

`AudioWaveMeter.update(level, elapsed, holdSeconds)` tracks peak hold
and amplitude ballistics for VU and PPM-style displays.
`truePeak(audio)` estimates the maximum amplitude of processed 48 kHz
PCM with the four-phase ITU-R BS.1770-5 Annex 2 FIR. Convert the result
with 20 log10 for dBTP. The offline implementation accepts up to two
million frames. `compare(a, b)` reports peak error, RMS error and the
normalized dot product of equally sized, aligned audio.

`AudioWaveLevels.loudnessWindows(audio, hops)` returns ungated LUFS at
100 ms intervals. Use 4 hops for momentary and 30 for short-term.
`lufs` returns the gated integrated measure. `loudnessRange` applies
EBU Tech 3342 gating and percentile calculation. These loudness methods
use 48 kHz mono or stereo input. The tests exercise reference waveforms
and ballistics in software.

### Rhythmic sections, mastering and export checks

`AudioWaveAnalysis.rhythmicSegments` returns half-open frame intervals
bounded by the inferred regular beat grid and clip edges. It reuses
the RMS attack detector and median-period grid estimator.

`AudioWaveMastering.normalize(audio, mode, target, ceiling)` applies
linear gain to the processed samples at 48 kHz. Mode 0 matches integrated
LUFS for mono or stereo, and mode 1 matches dBTP. Both enforce a true-peak
ceiling. If gain alone cannot reach the requested target within the
ceiling, the buffer is preserved. Use `AudioBuffer.normalize` for raw
sample-peak normalization.

`AudioWaveAudit.statistics` returns five values per channel: minimum,
maximum, absolute peak, mean and RMS. `verifyExport` decodes the written
file and compares its rate, channel layout, frame count and sample errors
against a reference buffer and caller-supplied peak and RMS tolerances.

### Configurable audio file export

`AudioBuffer.savePcm(path, bits, ditherSeed)` writes supported integer PCM
formats at 16, 24 or 32 bits. WAV, AIFF, AU and FLAC accept the combinations
supported by libsndfile. Pass -1 to disable dither or a 32-bit unsigned
seed to enable repeatable, two-draw TPDF at 16 or 24 bits. Quantization
uses the processed signal, with saturation at the signed PCM endpoints.

`AudioWaveFileExport.write(source, first, frames, path)` exports a
nonempty frame range. Set `sampleRate` to resample, or 0 to keep the
source rate. Set `bits` for integer PCM, or 0 for the existing default
selected by the extension. Set `ditherSeed` to use TPDF.
`normalization` is -1 for none, 0 for sample peak (dBFS), 1 for integrated
LUFS, or 2 for true peak (dBTP). Set `targetDb` and, for LUFS or true peak,
`ceilingDb`. Those two modes retain the mastering rate and channel
limits. Export uses a working copy and creates a new file exclusively.
