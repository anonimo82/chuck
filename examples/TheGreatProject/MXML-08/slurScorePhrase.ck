// MXML-08.02: slur Score Phrase.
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
part.measure("2") @=> ScoreMeasure next;
ScoreNote head, tail;
check(head.pitch(0,4,0,"") && tail.pitch(0,4,0,""),"set matching pitch");
check(measure.add(head,1,1,@(3,1),@(1,1),0)==0 &&
      next.add(tail,1,1,@(0,1),@(1,1),0)==0,"place adjacent notes across a bar line");
check(part.link(1,2,0,0,1,0),"add numbered phrase slur");
<<< "links", part.links.size() >>>;
