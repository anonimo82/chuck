// MXML-10.02: annotate Score Chord Symbol.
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
check(measure.direction(2,1,@(0,1),"Cmaj7",0),"attach a chord symbol");
<<< measure.directions[0].text >>>;
