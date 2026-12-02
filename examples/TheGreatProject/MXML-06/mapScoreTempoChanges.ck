// MXML-06.02: map Score Tempo Changes.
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
check(measure.direction(0,0,@(0,1),"",120) && measure.direction(0,0,@(1,1),"",60),"place two numeric tempo marks");
<<< "seconds after two quarter notes", score.secondsAt(0,0,@(2,1)) >>>;
