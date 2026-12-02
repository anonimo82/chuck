// MXML-04.03: notate Score Tuplet.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ScoreNote note;
check(note.rhythm(8,0,3,2),"notate a triplet eighth");
<<< "triplet eighth in quarter-note units", note.notatedLength() >>>;
