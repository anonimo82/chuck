// MXML-01.03: add Score Parts.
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
score.part("P2","Clarinet",1) @=> ScorePart wind;
check(wind!=null,"add another part");
<<< "independent score parts", score.parts.size() >>>;
