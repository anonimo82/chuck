// MXML-01.04: add Score Measures.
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
part.measure("2") @=> ScoreMeasure next;
check(next!=null,"create a second measure");
<<< "measure numbers", measure.number, next.number >>>;
