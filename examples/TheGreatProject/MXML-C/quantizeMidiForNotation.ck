// MXML-C06: quantize Midi For Notation.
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
check(input.addNote(0,43,100,0,60,90),"add MIDI note");
MusicScoreMidi.fromMidi(input,20,1,diagnostics) @=> MusicScore decoded;
check(decoded!=null && decoded.parts.size()>0,"convert MIDI to score");
decoded.parts[0] @=> ScorePart part;
part.measures[0].voiceNotes(1,1) @=> ScoreNote notes[];
int original[5];
check(input.noteData(0,0,original) && original[0]==43,"preserve the source onset");
for(auto note : notes) if(!note.rest) <<< "original tick and quantized onset", 43, note.onset >>>;
