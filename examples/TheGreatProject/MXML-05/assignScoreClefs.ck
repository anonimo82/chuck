// MXML-05.02: assign Score Clefs.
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
check(measure.clef(1,"G",2,0) && measure.clef(2,"F",4,0),"set treble and bass clefs");
<<< "staff clefs", measure.clefs[0], measure.clefs[1] >>>;
