# MidiFileIO (experimental)
Optional native Chugin using https://github.com/craigsapp/midifile . Obtain that dependency separately and set MIDIFILE to its absolute source directory. Build with make MIDIFILE=/path/to/midifile using a C++17 compiler on Linux or macOS. Dependency revision is not yet pinned. Windows build pending.

- MidiFileIO.tracks(path): track count or -1.
- MidiFileIO.events(path, track): event count (including metadata), or -1. Tracks are zero-based.
- MidiFileIO.copy(source, destination): parse and write a MIDI file, 1 on success, 0 on failure; not guaranteed byte-identical.
- MidiFileIO.writeNote(path, pitch, velocity, ticks): create a single-note MIDI file at 120 BPM, 480 ticks per quarter note, MIDI channel 1. Returns 1 or 0.

Existing outputs are not overwritten. Supports Standard MIDI File input/output (.mid/.midi); not audio synthesis or live MIDI. Arbitrary event editing, multi-note composition API, event data access, and build/runtime testing remain pending. Use offline with trusted files.

## Persistent MidiSequence

`MidiSequence.copyFrom(source)` snapshots the MIDI data and its
transpose and velocity controls independently.

`MediaTimelineSession` holds audio and MIDI sources, tracks and
alternative playlists in memory. Configure the sample rate, output
channel count, MIDI PPQ and base tempo at creation. Audio tracks accept
one to eight channels and use frame positions. MIDI tracks use ticks
at the session PPQ. Regions reference a source and an interval and can
be inserted, trimmed, split, joined or positioned end to end.
`duplicate` and `restore` make independent snapshots.

`MediaTimelinePlaylist.rippleDelete` trims regions intersecting a cut
and shifts the later regions. Groups can be assigned, moved together
and separated. `MediaTimelineRender.audioTrack` paints regions in
priority order with opacity, gain, envelopes and fades. Reverse and
tempo/pitch processing create new sources for the selected audio region.

`MediaTimelineTakes.punch` records a shared clock into multiple audio
tracks, with an optional event and sound threshold. `punchMidi`
collects events from a caller-opened MIDI input on the same VM clock.
Schedule the audio and MIDI calls in separate shreds for concurrent
takes. MIDI timestamps reflect when the shred received each message.
`cycle` creates alternative audio playlists and `comp` assembles
selected excerpts into a new playlist. `MediaTimelineMonitor` switches
between a dry input and a caller-supplied processed route, and plays
recorded audio through a selected sink.

`MediaTimelineMixer` patches two-channel strips and buses through ChucK
UGens. Strip roles cover tracks, auxiliaries, subgroups, master and
monitor outputs. `connect` selects individual channels and a pre- or
post-fader send. Incoming connections sum at the destination and
cycles in the managed graph are rejected. External I/O can be patched
to the strip inputs and outputs. Insert processors before the fader
with `MediaMixerStrip.insert`. An armed strip can capture the raw
input, processed pre-fader signal, or post-fader signal.

`MediaMixerGroup.configure` sets collective gain, mute, solo and arm.
The collective gain multiplies each strip fader. Strips support
equal-power mono panning, stereo balance and width. Edit their
`KeyframeCurve` points and call `automate` to sample the fader.
Call `refresh` on the mixer after changing strip or group controls.
`MediaMixerListen` selects an isolated PFL or AFL feed.
`MediaMidiPatch` routes caller-opened MIDI inputs to software
endpoints or caller-opened MIDI outputs.

`media_assets.py pack ARCHIVE.zip ASSET ...` consolidates source files
into a compressed transfer archive. `restore ARCHIVE.zip DIRECTORY`
extracts to a new directory. The archive contains source files.
Use `audio_file.py probe` and M4A export tags for file title, author,
identifier and description.

```chuck
@import "MidiFileIO";
MidiSequence sequence;
if(sequence.load("input.mid")) {
    12 => sequence.transpose;
    0.8 => sequence.velocityGain;
    <<< sequence.save("output.mid") >>>;
}
```

Each object retains an independent parsed Standard MIDI File. load(path) replaces data and resets controls only on success. loaded(), tracks(), events(track), ticksPerQuarter(), tickAt(track,index), sizeAt(track,index), byteAt(track,index,byteIndex), setVelocity(track,index,value), save(path), reset(), clear() are available. Indices are zero-based and event ticks are absolute. Invalid event reads return -1. setVelocity edits a stored nonzero note-on velocity (1–127); invalid edits return 0. transpose() is an integer getter/setter in [-127,127], default 0; invalid setters preserve and return the previous value. velocityGain() is a float getter/setter in (0,16], default 1; invalid setters return NaN. Export operates on a copy: transposes note-on, note-off and polyphonic key pressure pitches, rejects out-of-range pitches, and rounds/clamps nonzero note-on velocities to 1–127. Note-on with zero velocity stays zero; note-off velocities and other messages are unchanged. These global transforms include percussion channels. Existing files are never overwritten. No live MIDI, tempo editing, arbitrary insertion, or per-track transformations yet. File operations are synchronous offline. KeyframeCurve values may be passed directly (cast to int for transpose). 35 smoke checks and independent SMF event comparisons await execution.

## Procedural MIDI synthesis

MidiSequence.create(ticksPerQuarter,bpm) creates a sequence with one track and initial tempo. PPQ 1–32767, tempo 4–1000 BPM. addTrack() returns the zero-based track index or -1. addNote(track,tick,length,channel,pitch,velocity), addChord(track,tick,length,channel,int[] pitches,velocity), addCC(track,tick,channel,controller,value), addProgram(track,tick,channel,program), and addTempo(tick,bpm) return 1 on success, 0 on failure. Absolute ticks are bounded to 0x0fffffff; channels 0–15; pitch/controller/program/value 0–127, note-on velocity 1–127. Chords require unique pitches. Tempo changes are stored on track zero, duplicate ticks rejected. Edits are transactional, sorted after each insertion, and restricted to generated sequences. Limits: 256 tracks and one million events. Existing transpose/velocityGain controls apply at save; no automatic resolution of overlapping notes on the same pitch/channel. Copy-and-sort edits are offline, not realtime. No new dependencies. 34 new smoke checks plus independent SMF assertions await Windows testing.

## Paired-note editing

MidiSequence.notes(track) counts unambiguous note pairs; noteLength(track,index) reports their duration in ticks. Note indices follow note-on order, not raw event indices. setNote(track,index,tick,length,pitch,velocity) edits both paired messages while preserving channel and release velocity. quantize(track,grid,strength) moves note starts toward nearest grid ticks (ties upward), preserving lengths; shiftNotes(track,delta) shifts note pairs; scaleLengths(track,factor) changes durations (1/16–16, minimum one tick); removeNote(track,index) deletes both messages. Edits work on generated and imported PPQ sequences, not SMPTE timing. Unpaired notes, same-channel/pitch overlaps, nonpositive durations and edits causing overlaps are rejected transactionally. Non-note events retain ticks except end-of-track may extend. Notes are paired within a track, not across tracks. Existing transpose and velocityGain apply on save. Offline operations, one million event limit for edits. 40 new checks and independent SMF verification await Windows compilation/testing.

## Offline MIDI-to-PCM synthesis

renderFrames(sampleRate) returns the mono sample count or -1. renderSamples(sampleRate,float[] samples) fills an exact-size preallocated PCM array; invalid requests leave it unchanged. Rates 8000–96000 Hz, maximum 32 Mi samples and 100 million summed voice samples. PPQ tempo events across tracks are honored (default 120 BPM); simultaneous tempo events resolved in track/event order. Notes are paired within tracks. Unmatched and overlapping same-pitch/channel notes within a track are rejected. Equal-tempered sine synthesis, fixed 0.25 voice gain, velocity scaling, up to 5 ms edge ramps and final clipping. Transpose and velocityGain apply. Channel 10 percussion and pitches at/above Nyquist are rejected; program changes, sustain, controllers and pitch bend are ignored. Not a General MIDI instrument renderer. Duration includes trailing events. No new dependency. PCM can be passed to AudioBuffer.importSamples(rate,1,samples). Native validation pending.

Simultaneous note boundaries are paired with note-offs (including velocity-zero note-ons) before note-ons at the same tick. Adjacent notes of the same channel and pitch are supported; genuine overlaps and nonpositive durations remain rejected. Regression tests added; native validation pending.

## Fixed-block pitch sequence import

importPitches(ticksPerQuarter,bpm,blockSeconds,channel,velocity,int[] pitches) replaces the sequence with one track and initial tempo. Values -1 (silence) or 0–127; adjacent equal pitches are merged into one note. Tick boundaries are rounded independently from absolute block positions. Requires 1–100000 entries, 1–32767 PPQ, BPM 4–1000, positive block seconds up to 60, at least one tick per block and total ticks <=0x0fffffff. Channel 0–15, velocity 1–127. Trailing silence does not extend the last MIDI event. Success resets transpose/velocity gain, failure preserves previous sequence. All-silent input produces a tempo-only track. Compatible with AudioBuffer.detectPitches; no new native dependency. Native validation pending.

## Animated piano-roll video

exportPianoRoll(sampleRate,cursorFrame,width,height,int[] pixels) renders the entire MIDI sequence into opaque RGBA8, time horizontally and all 128 pitches vertically (highest at top). Uses the existing audio render tempo map, note pairing, transpose and validation, including rejection of percussion channel 10 and pitches above Nyquist. Inactive notes are blue (48,112,192), active notes orange (255,192,64), playhead white, background black. Active intervals are half-open; cursor may equal total rendered frames. Dimensions width 1–4096, height 128–4096, up to 4194304 pixels, exact RGBA output size; bounded rectangle work. Failure preserves output. The example piano_roll_video.ck combines renderSamples with VideoWriter.openAV/appendAV at 48000 Hz and 25 fps, padding final audio block with silence. Sine synthesis, not General MIDI instrument emulation; no new dependency. Native validation pending.

## Static velocity-colored piano roll

exportStaticPianoRoll(width,height,rgb,backgroundRGB,int[] pixels) draws all paired notes across the sequence's tempo-aware duration, high pitches at top, no playhead. Each pixel interpolates background and note color by processed velocity/127; highest velocity wins overlaps. Both RGB values 0–0xffffff, opaque RGBA8, width 1–4096, height 128–4096, max 4194304 pixels, exact output array. Uses the existing pairing and tempo map with 96000 Hz internal time resolution and existing duration/work limits; unlike audio synthesis, accepts percussion and does not require audible pitch. Transpose and velocityGain apply. Invalid inputs preserve output. Existing animated exportPianoRoll method unchanged; static method has a distinct name to avoid identical argument signatures. Example static_piano_roll.ck saves a PNG via RasterImage. No new dependencies. Native validation pending.

## Editable vector piano roll

pianoRollRectCount() returns the paired note count (0–4096), or -1 on invalid sequence or exceeded limits. exportPianoRollRects(width,height,rgb,float[] rects) exports exactly six floats per note: x,y,width,height,packed RGB,opacity (processed velocity/127). Same visual tempo map, transpose, percussion support and resource limits as the static piano roll; fractional coordinates retain subpixel note geometry. Width 1–4096, height 128–4096, RGB 0–0xffffff. Failure preserves output. Use VectorImage.importRects to create editable SVG shapes without rasterization. Overlaps composite by SVG document order, not the raster exporter's maximum velocity rule. Example vector_piano_roll.ck. No new dependencies. Native validation pending.

## MIDI note geometry in 3D

exportNoteBoxes(timeSpan,pitchStep,heightScale,float[] boxes) exports six floats per paired note: xmin,ymin,zmin,xmax,ymax,zmax. Use pianoRollRectCount() to allocate six values per note, 1–4096 notes required. Time is centered across timeSpan using the visual tempo map, pitch centered at MIDI 63.5 with width 0.8*pitchStep, Z from zero to processed velocity/127*heightScale. All three scales finite 0.001–1000000. Same visual timing and resource limits, transpose, velocityGain and percussion support as vector piano roll. Invalid inputs preserve output. Pass boxes to Model3D.createBoxes for a single mesh with independent closed note solids. Example note_geometry.ck. Visualization, not acoustic modeling. No new dependencies; native validation pending.

## Timestamped MIDI capture

MidiCapture.create(ticksPerQuarter,bpm) initializes a fixed-tempo event buffer (TPQ 1–32767, BPM 4–1000). append(seconds,status,data1,data2) accepts explicit nonnegative nondecreasing elapsed seconds and MIDI channel voice statuses 0x80–0xef, with 7-bit data. Program change and channel pressure require data2=0 and store two bytes; all other channel voice messages store three bytes. Equal timestamps retain arrival order. tickAt rounds elapsed seconds * TPQ * BPM / 60 to the nearest tick (half upward), bounded to 0x0fffffff. count(), secondsAt(index), tickAt(index), sizeAt(index), byteAt(index,byteIndex) inspect the recording; invalid index returns -1. clear() empties events while preserving configuration. Invalid create/append preserve state. Maximum one million messages; no system/SysEx or running status. This buffer accepts caller-provided timestamps and does not open a device, save SMF or manage sessions yet. Native validation pending.

## MIDI capture persistence and device bridge

appendMessage(seconds,data1,data2,data3) accepts the three fields of native MidiMsg; for program change and channel pressure the unused third field is ignored. The caller opens MidiIn and drains it using recv(msg); elapsed time can be computed from ChucK now relative to a start time. This is receive-time stamping, not a hardware timestamp guarantee. save(path) exports a single-track Standard MIDI File at the configured TPQ and fixed tempo, preserving arrival order at equal ticks. Existing files are not overwritten. The in-memory recording is unchanged. Example (requires an actual MIDI input):

```chuck
@import "MidiFileIO";
MidiIn input;
MidiMsg msg;
MidiCapture recorder;
if(!input.open(0)) me.exit();
recorder.create(480,120);
now => time started;
while(now-started < 10::second) {
    while(input.recv(msg)) recorder.appendMessage((now-started)/second,msg.data1,msg.data2,msg.data3);
    1::ms => now;
}
recorder.save("recording.mid");
```

Native validation pending; automated tests use constructed MidiMsg objects, not physical devices.

## MIDI recording sessions

start(clockSeconds) starts a new recording and clears previous events; pause(clockSeconds), resume(clockSeconds), stop(clockSeconds) control its lifecycle. All clocks are caller-provided nonnegative monotonic seconds, e.g. (now-origin)/second. recordMessage(clockSeconds,data1,data2,data3) records only while active and excludes paused time. sessionState(): 0 manual, 1 recording, 2 paused, 3 stopped. durationAt(clockSeconds) reports active elapsed duration as of the supplied clock without changing state; invalid queries return -1. Invalid transitions and messages leave state unchanged. Manual append/appendMessage are available in mode 0 only; clear/create return to manual mode. save works on the current event snapshot, including while recording; SMF duration ends at the last event, not necessarily stop time. Pause does not synthesize note-offs or reconcile discarded events; callers must handle held notes and controllers across pauses. Hardware and native validation pending.

### Mixer automation and MIDI editing

Import `MediaAutomationLane.ck` to read, insert or update a `KeyframeCurve`
in timeline coordinates. Set `origin`, `rate` and `offset` to map the
timeline to curve time. `write(time, value, mode)` accepts the curve's
interpolation names. Call `apply(time, strip, target)` with target 0
(gain), 1 (pan) or 2 (mute), then call `mixer.refresh()` to update the
signal path. `apply(time, route)` sets send gain. Call
`emit(time, endpoint, status, selector)` for CC, pitch bend, channel or
polyphonic pressure and program change. The caller schedules sampling
and dispatch. Bend uses unsigned 14-bit values. The selector is the
controller number for CC or the note number for polyphonic pressure.

`MediaMixerScene.capture(mixer)` stores strip gain, VCA, pan, width,
mono, mute, solo, arm and send gain in memory. `recall(mixer)` restores
them on the same mixer and requires the captured strip and route layout.

The optional final channel argument to `setNote` edits both messages.
`quantize(track, grid, strength, threshold, swing)` preserves note length.
Threshold is the maximum distance in ticks, and swing offsets odd grid
points by a fraction of the grid in [-0.5, 0.5].
`transposeNotes(track, indices, semitones)` uses zero-based note indices.
`articulateNote(track, index, next, offset)` places the note end at the
next onset plus a tick offset. Use zero for legato or a positive offset
for overlap between different keys. `splitNote(track, index, tick)`
takes an interior tick. `joinNotes(track, index, next)` combines two
notes of the same pitch and channel, retaining the first onset and
velocity and the final release. Note edits require unambiguous pairs.

`addEvent(track, tick, bytes)`, `setEvent(track, index, tick, bytes)`,
`duplicateEvent(track, index, tick)` and `removeEvent(track, index)`
edit non-note events in PPQ sequences. Indices refer to the current
tick-sorted event list. Channel messages include the status and required
data bytes. Meta messages include the status, type and variable-length
payload size. SysEx messages include the status and payload. Paired note
edits use the note API. End-of-track is maintained by the sequence.

### Chord editing and musical time

`noteData(track, index, fields)` reads five integers in the order tick,
length, channel, pitch and velocity. `setNotes(track, rows)` takes a flat
array of six-integer rows containing the note index followed by these
fields. Compute replacement rows with ChucK expressions and submit
them together. All indices refer to the original note order and the
whole edit rolls back on invalid values or ambiguous note pairing.

`MediaMidiScale.configure(tonic, pitchClasses)` uses a 12-bit mask relative
to the tonic. `nearest(pitch)` snaps to the nearest enabled pitch, choosing
the lower pitch on ties. `addChord` expands zero-based upward scale degrees
and reuses the sequence chord writer. `frequency(cents, a4)` and
`centsAt(frequency, a4)` convert fractional pitches for synthesis with a
caller-selected tuning reference and optional per-pitch offsets.

Use CC 0 and 32 before Program Change for bank selection.
`duplicateMidiRegion(track, region, start, independent, channel)` retains
the original non-destructive region range. Linked copies share the asset.
Independent copies own a new asset and can retain all channels (`-1`)
or one channel. Non-channel events remain available in the filtered asset.

`addTempoRamp(firstTick, lastTick, fromBpm, toBpm, steps)` adds a linear BPM
ramp approximated by discrete tempo events, including its endpoint.
The tick interval must be free of existing tempo events.
`MediaMusicalTime.load(sequence)` snapshots track-zero tempo and time
signature events from a PPQ sequence. The defaults are 120 BPM and 4/4.
Bars are zero-based. A meter change within a bar truncates it and starts
the next bar at the change. Quarter-note beat coordinates and fractional
beats within a bar are both supported. Use `unitsAt` and `tickAtUnits`
with an audio sample rate or a video frame rate, and round as needed.

`MediaTimeAnchor.set(value, useTicks)` stores either seconds or ticks.
Resolve its other coordinate through the current musical-time map.
`MediaMetronome.configure` sets the number of subdivisions and the levels
of downbeats, beats and subdivisions. `clicks` produces a schedule of
time and level pairs, while `play` sends impulses to a ChucK UGen over
the requested bar range.

### Clip launch and synchronization

Bind a `MediaClipCue` to an audio or MIDI range in a timeline session.
Audio ranges use frames and carry a separate musical duration in ticks.
MIDI ranges and durations use ticks. Use `MediaClipLauncher.launchTick`
with a musical map to quantize a requested time to a meter beat, bar or
subdivision. `playScene` launches mixed cues at one ChucK time. Audio
and MIDI output lists correspond to cue indices. Use distinct MIDI
destinations or non-conflicting note channels when playing concurrent cues.

`placeScene` writes repeated scenes to the selected linear playlists.
`placeFollow` writes a bounded chain with per-slot repeat counts and
transition weights. The last weight in each row represents a stop.
Pass draws in [0,1) for deterministic or randomized transitions.
Failed placement rolls back the added assets and regions. Audio fitting
stretches a copy to the duration represented by the mapped endpoints at
unchanged pitch. MIDI playback schedules events through the tempo map,
skips unmatched releases at the start, and releases held notes on stop
or at clip end. Stopping a cue silences it immediately. A stopped playback
shred remains active until its pending wait or audio loop returns.

`MediaMidiClock` emits start, 24 timing pulses per quarter note and stop.
As an endpoint it tracks start, stop, continue, song position, pulse count
and tempo measured from pulse intervals. `MediaTimecode` sends forward
MTC quarter-frame groups, receives forward or reverse groups and exposes
the transmitted label. Full-frame MTC and the single-byte MMC command
subset have byte-array codecs for a caller-provided SysEx transport.
LTC encoding and bounded forward frame decoding use mono PCM, a known
rate code and sample rate. The scanner can find a frame in an unaligned
buffer. Clock and timecode tests use software endpoints and PCM fixtures.

### Timeline bounce, video and stems

`MediaTimelineBounce.mix(session, tracks, map, result)` bounces selected
audio and MIDI tracks on one sample clock. Mono feeds each output channel.
Multichannel tracks use the session output layout. Audio tracks retain
the existing playlist layering rules. MIDI regions add together with
region gain, use the session conductor, and use the existing bounded
offline sine synthesis. A note crossing a trim is clipped to the
region and starts fresh at its boundary. `play` schedules the resulting
mix to ChucK UGens.

`MediaTimelineVideo.bind(session, path, firstSample)` associates a video
with a position in session samples. `sampleAt` converts timestamps relative
to the first displayed image. `writeSession` writes the timeline bounce
with the bound picture. `write` takes main audio on the session timeline
and an optional overlay with a video-relative sample offset and gain.
Pass the overlay alone for dubbing. A/V export verifies integer,
constant frame timing, writes FFV1 and PCM S16LE to MKV, and aligns audio
to cumulative video-frame boundaries. Audio beyond the picture is
trimmed and uncovered spans receive silence. Use `extract` or
`decodedAudio` to retrieve a soundtrack. Decoding the soundtrack leaves
its original start offset to the caller. `muxFinal` uses stream copy
for a ready audio file and compatible output container.

`MediaTimelineStems.capture` captures selected track, group and bus
post-fader taps in one pass on the current audio sample clock. Specify
one or two channels per stem, with up to eight channels in total.
`save(index, prefix)` publishes one WAV with a stable role and strip
index in its name. Each output uses exclusive creation.

### Asset exchange and programmable timeline edits

`MediaTimelineExchange.importAudio` and `importMidi` load independent
assets, including WAV and SMF. Audio can be explicitly resampled to the
session rate. MIDI must match the session PPQ. Use `AudioWaveFileExport`
for audio asset or range export, and `exportMidi` for a tick range.
`exportRegion` reads a region from the selected playlist. Audio export
bakes gain, envelope and fades and starts the file at local frame zero.
MIDI export keeps PPQ and track layout, rebases events, clips paired notes
at both boundaries, and carries the preceding tempo, meter, key signature
and bank/program selection when the range has no replacement at its start.
Rearticulated notes follow events at the start tick. `MidiSequence.save` is
also available for a whole SMF asset.

`MediaTimelineControl.bind(session)` enables transactional edits of the
track layout. Pass `apply` or `schedule` arrays of integer operations.

| Operation | Integer record |
| --- | --- |
| Add track | `[0, channels, midiFlag]` |
| Add region | `[1, track, asset, sourceStart, start, length]` |
| Move region | `[2, track, region, start]` |
| Remove region | `[3, track, region]` |
| Select playlist | `[4, track, playlist]` |

A successful batch replaces the track layout, increments `revision` and
broadcasts `changed` after publication. Reacquire track and region handles
after a successful batch. `schedule` copies the operation rows before
waiting for the supplied ChucK time.

For OSC, register the desired addresses on your `OscIn`. Use the integer
arguments from the table without the operation code for
`/timeline/track/add`, `/timeline/region/add`, `/timeline/region/move`,
`/timeline/region/remove` and `/timeline/playlist/select`. Pass received
messages to `receive`, or use `poll(input, limit)` to drain a bounded
number of queued messages. The controller consumes messages from the
receiver configured by the caller.
