# Symbolic music score

Import `MusicScore.ck` for the in-memory score model. Create named parts
with one or more staves, assign an instrument name and optional MIDI
program per staff, and group adjacent parts with half-open index ranges.
Part-group ranges can nest. Each part owns ordered measures with staff
attributes and notes identified by staff and voice. Staff and voice
numbers are one-based.

Onsets, durations and measure spans are reduced fractions of a quarter
note in `vec2` values. `ScoreTime` checks, compares and adds them exactly
within the numerator and denominator limits. `meter` takes the written
numerator and denominator plus the actual span, so a pickup can be
shorter. New measures inherit staff attributes and the nominal meter.

Set pitch before adding a pitched note. Spell pitches as C through B
with an octave, semitone alteration, and an independent printed
accidental. The measure stores diatonic, chromatic and octave transposition
and `soundingPitch` computes the numeric sounding pitch. Set the notated
value, dots and tuplet ratio with `rhythm`. The actual duration is stored
separately. Equal onsets within a staff and voice form a chord. Different
voices may overlap. `voiceNotes` returns the ordered notes of one voice.

Use `direction` kinds 0 for tempo, 1 for agogic text, 2 for a chord symbol,
3 for general text and 4 for dynamics. `secondsAt` integrates the tempo
changes of the selected part. Directions, dynamics, articulations,
ornaments and lyric verses are available to callers. Parts store ties
and numbered slurs as links between notes. Ties require matching
spelling, staff, voice and adjacent durations. Measures store repeat
boundaries, ending starts and stops, and coda and segno labels.

The model stores expressive and navigation markings symbolically.
Tempo integration follows written measure order and applies numeric
tempo changes. File I/O, score transformations and conversion are
separate capabilities.

## Editing and interchange

`ScorePart.at` returns a note. `replaceNote` validates the replacement's
placement and requires an unlinked note. `removeNote` removes its links
and updates indices in the remaining ones. Chord membership is updated
in the affected voice.

`MusicXMLDocument` loads and saves XML and `.mxl`, parses and serializes
XML in memory, and converts score-partwise (1) and score-timewise (2).
Cross-form conversion requires aligned measures with matching attributes
and a consistent set of parts. Files are created exclusively. The reader
uses libxml2 without external resource loading and MiniZip without
extracting entries to disk. XML entries are bounded to 8 MiB.
The native document keeps the XML tree and provides child/sibling access.

`MusicScoreXml.read(document, metadata, diagnostics)` validates and maps
the supported notation into the score model. `write` performs the reverse
mapping. Metadata slots contain work and movement titles and stay at the
I/O boundary. Advanced notation and unsupported metadata may be omitted
from the typed model. Callers can inspect the diagnostic strings. The
raw document APIs retain XML content through supported conversions. The
typed adapter models timed pitched notes, rests, basic harmonies and
directions, a simple meter per bar and a primary instrument per part.

`MusicScoreMidi.fromMidi` imports a PPQ sequence by track and channel,
assigns overlapping notes to voices, inserts rests, splits notes across
bars with ties and preserves numeric velocities. A grid of 0 keeps the
source timing. A positive grid applies the existing quantizer to a copy.
It reads the conductor track for tempo, meter and key. Supported CCs are
1, 7, 10, 11 and 64. The XML adapter maps damper-pedal state (CC64).
Other controller data stays in the source and is reported on import.

`toMidi` applies a caller-supplied `ScoreMidiPolicy` for velocity, gate
and trill subdivision. The caller supplies bar indices in playback order.
`itinerary` can construct an order for simple repeats, numbered endings,
Da Capo, Dal Segno, To Coda and Fine at measure boundaries, or the caller
can supply an explicit order. The first part supplies the exported
conductor. Parts use one MIDI channel each, with the primary staff's
program. Fractional pitch is rounded and reported. The symbolic clock
is available through `secondsAt`.
