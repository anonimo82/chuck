// MXML-02.05: insert Score Rest.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MusicScore score;
score.part("P1","Piano",2) @=> ScorePart part;
check(part!=null,"create part");
part.measure("1") @=> ScoreMeasure measure;
check(measure!=null,"create measure");
ScoreNote silence;
check(measure.add(silence,1,1,@(0,1),@(1,1),1)==0 && silence.rest,"insert a rest");
<<< "is rest", silence.rest >>>;
