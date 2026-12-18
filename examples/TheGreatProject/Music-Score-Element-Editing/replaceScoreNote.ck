// MXML-11.02: replace Score Note.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MusicScore score;
score.part("P1","Piano",1) @=> ScorePart part;
part.measure("1") @=> ScoreMeasure measure;
ScoreNote note;
check(note.pitch(0,4,0,"") && measure.add(note,1,1,@(0,1),@(1,1),0)==0,"insert C4");
ScoreNote replacement;
check(replacement.pitch(4,4,0,"") && part.replaceNote(0,0,replacement,1,1,@(0,1),@(1,1),0),"replace note");
<<< part.at(0,0).soundingPitch(0,0) >>>;
