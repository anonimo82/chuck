// MXML-02.04: add Rational Score Durations.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ScoreTime.add(@(1,3),@(1,6)) => vec2 duration;
check(duration==@(1,2),"add durations exactly");
<<< "rational duration", duration >>>;
