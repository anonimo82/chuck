// MXML-C04: infer Score Chords From Midi.
@import "../../../tools/multimedia/music/MusicScoreMidi.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence input;
string diagnostics[0];
check(input.create(480,120),"create MIDI sequence");
check(input.addNote(0,0,480,0,60,90),"add MIDI note");
check(input.addNote(0,0,480,0,64,90),"add MIDI note");
MusicScoreMidi.fromMidi(input,0,1,diagnostics) @=> MusicScore decoded;
check(decoded!=null && decoded.parts.size()>0,"convert MIDI to score");
decoded.parts[0] @=> ScorePart part;
part.measures[0].voiceNotes(1,1) @=> ScoreNote notes[];
check(notes[1].chord,"find a second pitch sharing the first onset");
<<< "chord member", notes[1].soundingPitch(0,0) >>>;
