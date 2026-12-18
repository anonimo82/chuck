// MXML-02.02: shift Score Octave.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ScoreNote low, high;
check(low.pitch(0,3,0,"") && high.pitch(0,4,0,""),"notate two Cs");
<<< "semitones between octaves", high.soundingPitch(0,0)-low.soundingPitch(0,0) >>>;
