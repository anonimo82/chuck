// MXML-05.03: transpose Score Staff.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MusicScore score;
score.part("P1","Piano",2) @=> ScorePart part;
check(part!=null,"create part");
part.measure("1") @=> ScoreMeasure measure;
check(measure!=null,"create measure");
ScoreNote note;
check(measure.transpose(1,-1,-2,0) && note.pitch(0,4,0,""),"notate a transposing staff");
<<< "written C sounds at MIDI pitch", note.soundingPitch(measure.chromatic[0],0) >>>;
