// MXML-04.02: dot Score Rhythm.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ScoreNote note;
check(note.rhythm(8,1,1,1),"notate a dotted eighth");
<<< "dotted eighth in quarter-note units", note.notatedLength() >>>;
