// MXML-06.03: mark Score Rubato.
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
check(measure.direction(1,1,@(0,1),"rubato",0),"add a symbolic tempo direction");
<<< "direction", measure.directions[0].text >>>;
