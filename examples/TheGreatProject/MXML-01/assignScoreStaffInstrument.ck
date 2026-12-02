// MXML-01.06: assign Score Staff Instrument.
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
check(part.instrument(2,"Piano",0),"assign instrument to second staff");
<<< "staves and second program", part.staves, part.programs[1] >>>;
