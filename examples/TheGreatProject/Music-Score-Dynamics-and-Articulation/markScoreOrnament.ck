// MXML-07.03: mark Score Ornament.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ScoreNote note;
check(note.expression(2,"trill"),"add ornament");
<<< note.ornaments[0] >>>;
