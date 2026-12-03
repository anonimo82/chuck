// MXML-C22: schedule Score In Chuc K.
@import "../../../tools/multimedia/music/MusicScoreMidi.ck";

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
check(score.tempo(120),"set score tempo");
score.secondsAt(0,0,note.length)::second=>dur elapsed;
now=>time start;
elapsed=>now;
<<< "elapsed ChucK seconds",(now-start)/second >>>;
