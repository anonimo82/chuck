// MXML-C09: import Midi Tempo Meter.
@import "../../../tools/multimedia/music/MusicScoreMidi.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence input;
string diagnostics[0];
check(input.create(480,90),"create MIDI sequence");
check(input.addEvent(0,0,[255,88,4,3,2,24,8]),"set conductor tempo and meter");
check(input.addNote(0,0,480,0,60,90),"add MIDI note");
MusicScoreMidi.fromMidi(input,0,1,diagnostics) @=> MusicScore decoded;
check(decoded!=null && decoded.parts.size()>0,"convert MIDI to score");
decoded.parts[0] @=> ScorePart part;
<<< "meter and seconds per quarter", part.measures[0].beats, part.measures[0].beatUnit, decoded.secondsAt(0,0,@(1,1)) >>>;
