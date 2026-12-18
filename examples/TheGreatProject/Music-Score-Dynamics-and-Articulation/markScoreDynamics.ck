// MXML-07.01: mark Score Dynamics.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ScoreNote note;
check(note.expression(0,"mf"),"add dynamic");
<<< note.dynamics[0] >>>;
