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
