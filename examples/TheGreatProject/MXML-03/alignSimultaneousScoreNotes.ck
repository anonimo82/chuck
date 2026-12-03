// MXML-03.02: align Simultaneous Score Notes.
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
check(measure.add(root,1,1,@(0,1),@(1,1),0)==0 && measure.add(tone,2,1,@(0,1),@(1,1),0)==1,"simultaneous events on separate staves");
<<< "events in the two staves", measure.voiceNotes(1,1).size(), measure.voiceNotes(2,1).size() >>>;
