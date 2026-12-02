// MXML-C02: infer Score Rests From Midi.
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
check(input.addNote(0,480,480,0,60,90),"add MIDI note");
MusicScoreMidi.fromMidi(input,0,1,diagnostics) @=> MusicScore decoded;
check(decoded!=null && decoded.parts.size()>0,"convert MIDI to score");
decoded.parts[0] @=> ScorePart part;
part.measures[0].voiceNotes(1,1) @=> ScoreNote notes[];
check(notes[0].rest,"find initial silence");
<<< "inferred rest length", notes[0].length >>>;
