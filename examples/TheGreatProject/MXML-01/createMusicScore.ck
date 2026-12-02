// MXML-01.01: create Music Score.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MusicScore score;
check(score.tempo(120),"set default tempo");
<<< "parts in the new score", score.parts.size() >>>;
