// MXML-03.03: write Independent Score Voices.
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
ScoreNote root, tone;
check(root.pitch(0,4,0,"") && tone.pitch(2,4,0,""),"notate C and E");
check(measure.add(root,1,1,@(0,1),@(2,1),0)==0 && measure.add(tone,1,2,@(1,1),@(1,1),0)==1,"overlap separate voices");
<<< "events in the two voices", measure.voiceNotes(1,1).size(), measure.voiceNotes(1,2).size() >>>;
