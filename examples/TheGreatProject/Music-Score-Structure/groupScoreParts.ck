// MXML-01.02: group Score Parts.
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
check(score.part("P2","Clarinet",1)!=null && score.group("Duo",0,2),"group the first two parts");
<<< "group spans both parts", score.parts.size() >>>;
