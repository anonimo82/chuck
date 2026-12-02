// MXML-04.04: set Notated Score Rhythm.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ScoreNote note;
check(note.rhythm(4,0,1,1),"notate a quarter note");
<<< "quarter-note duration", note.notatedLength() >>>;
