// MXML-05.01: set Score Key Signature.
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
check(measure.key(1,-2,"minor"),"assign a minor key with two flats");
<<< "circle-of-fifths position", measure.fifths[0] >>>;
