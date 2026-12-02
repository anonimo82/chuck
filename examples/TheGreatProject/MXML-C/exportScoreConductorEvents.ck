// MXML-C19: export Score Conductor Events.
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
check(measure.meter(3,4,@(3,1)) && measure.direction(0,0,@(0,1),"",90),"mark conductor tempo and meter");
ScoreMidiPolicy policy;
MidiSequence sequence;
string diagnostics[0];
check(MusicScoreMidi.toMidi(score,sequence,480,[0],policy,diagnostics),"convert score to MIDI");
for(0=>int index; index<sequence.events(0); index++) if(sequence.byteAt(0,index,0)==255) <<< "meta event", sequence.byteAt(0,index,1) >>>;
