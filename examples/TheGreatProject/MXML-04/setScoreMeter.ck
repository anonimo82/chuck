// MXML-04.01: set Score Meter.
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
check(measure.meter(3,8,@(1,1)),"configure a pickup in 3/8");
<<< "meter and pickup span", measure.beats, measure.beatUnit, measure.span >>>;
