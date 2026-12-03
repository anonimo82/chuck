// MXML-IO.09: report Music Conversion Loss.
@import "../../../tools/multimedia/music/MusicScoreXml.ck";
@import "../../../tools/multimedia/music/MusicScoreMidi.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence input;
string diagnostics[0];
check(input.create(480,120) && input.addNote(0,0,480,0,60,90) && input.addCC(0,12,0,74,1),"prepare MIDI");
check(MusicScoreMidi.fromMidi(input,0,1,diagnostics)!=null && diagnostics.size()>0,"collect conversion warnings");
for(auto warning : diagnostics) <<< warning >>>;
