// MXML-11.03: query Score Note.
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
part.at(0,0) @=> ScoreNote found;
check(found!=null,"find first note in first measure");
<<< "pitch and duration", found.soundingPitch(0,0), found.length >>>;
