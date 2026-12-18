// MXML-02.01: set Score Pitch.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ScoreNote note;
check(note.pitch(2,4,0,"natural"),"notate E natural");
<<< "sounding MIDI pitch", note.soundingPitch(0,0) >>>;
