// MXML-C10: import Midi Velocity.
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
check(input.addNote(0,0,480,0,60,104),"add MIDI note");
MusicScoreMidi.fromMidi(input,0,1,diagnostics) @=> MusicScore decoded;
check(decoded!=null && decoded.parts.size()>0,"convert MIDI to score");
decoded.parts[0] @=> ScorePart part;
<<< "symbolic note velocity", part.at(0,0).velocity >>>;
