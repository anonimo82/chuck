// MXML-07.02: mark Score Articulation.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ScoreNote note;
check(note.expression(1,"staccato"),"add articulation");
<<< note.articulations[0] >>>;
