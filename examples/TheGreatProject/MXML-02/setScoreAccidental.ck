// MXML-02.03: set Score Accidental.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ScoreNote note;
check(note.pitch(0,4,0.5,"quarter-sharp"),"notate a quarter-sharp");
<<< note.accidental, note.soundingPitch(0,0) >>>;
