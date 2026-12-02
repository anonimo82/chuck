// MXML-06.01: set Score Tempo.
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
check(score.tempo(120),"set BPM");
<<< "seconds after one quarter note", score.secondsAt(0,0,@(1,1)) >>>;
