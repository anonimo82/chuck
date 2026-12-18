// MXML-C08: import Midi Channel Instrument.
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
check(input.addProgram(0,0,2,71),"assign clarinet program");
check(input.addNote(0,0,480,2,60,90),"add MIDI note");
MusicScoreMidi.fromMidi(input,0,1,diagnostics) @=> MusicScore decoded;
check(decoded!=null && decoded.parts.size()>0,"convert MIDI to score");
decoded.parts[0] @=> ScorePart part;
<<< "channel and program", part.midiChannel, part.programs[0] >>>;
