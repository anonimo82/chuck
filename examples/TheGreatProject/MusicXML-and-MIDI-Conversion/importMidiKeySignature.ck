// MXML-C07: import Midi Key Signature.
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
check(input.addEvent(0,0,[255,89,2,254,1]),"write key-signature meta event");
check(input.addNote(0,0,480,0,61,90),"add MIDI note");
MusicScoreMidi.fromMidi(input,0,1,diagnostics) @=> MusicScore decoded;
check(decoded!=null && decoded.parts.size()>0,"convert MIDI to score");
decoded.parts[0] @=> ScorePart part;
<<< "fifths and accidental", part.measures[0].fifths[0], part.at(0,0).accidental >>>;
