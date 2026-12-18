// MXML-C11: import Midi Pedal Controller.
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
check(input.addCC(0,120,0,64,127),"add sustain controller");
check(input.addNote(0,0,480,0,60,90),"add MIDI note");
MusicScoreMidi.fromMidi(input,0,1,diagnostics) @=> MusicScore decoded;
check(decoded!=null && decoded.parts.size()>0,"convert MIDI to score");
decoded.parts[0] @=> ScorePart part;
for(auto direction : part.measures[0].directions)
    if(direction.kind==5) <<< "controller and value", direction.text, direction.value >>>;
