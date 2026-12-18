// MXML-09.02: set Alternate Score Endings.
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
check(measure.ending(1,[1,3]) && measure.ending(2,[1,3]),"mark an ending for passes one and three");
<<< "ending passes", measure.endingNumbers[0], measure.endingNumbers[1] >>>;
