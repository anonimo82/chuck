// MXML-10.01: add Score Lyric Syllable.
@import "../../../tools/multimedia/music/MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ScoreNote note;
check(note.lyric(1,"lu","begin") && note.lyric(2,"la","single"),"add a syllable to each numbered verse");
<<< "verses one and two assigned" >>>;
