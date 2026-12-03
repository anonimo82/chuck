// MXML-01.05: organize Score Voices.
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
ScoreNote lead, bass;
check(lead.pitch(0,4,0,"") && bass.pitch(5,3,0,""),"set pitches");
check(measure.add(lead,1,1,@(0,1),@(1,1),0)==0 && measure.add(bass,1,2,@(0,1),@(1,1),0)==1,"place two voices");
<<< "events per voice", measure.voiceNotes(1,1).size(), measure.voiceNotes(1,2).size() >>>;
