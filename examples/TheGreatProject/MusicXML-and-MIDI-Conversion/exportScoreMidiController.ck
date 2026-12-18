// MXML-C21: export Score Midi Controller.
@import "../../../tools/multimedia/music/MusicScoreMidi.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MusicScore score;
score.part("P1","Piano",1) @=> ScorePart part;
part.measure("1") @=> ScoreMeasure measure;
ScoreNote note;
check(note.pitch(0,4,0,"") && measure.add(note,1,1,@(0,1),@(1,1),0)==0,"insert C4");
check(measure.direction(5,1,@(0,1),"64",127),"set sustain on");
ScoreMidiPolicy policy;
MidiSequence sequence;
string diagnostics[0];
check(MusicScoreMidi.toMidi(score,sequence,480,[0],policy,diagnostics),"convert score to MIDI");
for(0=>int index; index<sequence.events(1); index++) if((sequence.byteAt(1,index,0)&240)==176) <<< "controller and value", sequence.byteAt(1,index,1), sequence.byteAt(1,index,2) >>>;
