// MXML-09.01: repeat Score Measures.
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
check(measure.repeats(1,0) && next.repeats(0,2),"mark both ends of a repeat");
<<< "repeat marked for two passes" >>>;
