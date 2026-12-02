// MXML-IO.07: exchange Music Xml Titles.
@import "../../../tools/multimedia/music/MusicScoreXml.ck";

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
MusicXMLDocument xml;
string diagnostics[0], decodedTitles[0];
check(MusicScoreXml.write(score,xml,1,["Work & study","Movement one"],diagnostics) &&
      MusicScoreXml.read(xml,decodedTitles,diagnostics)!=null,"round-trip the document titles");
<<< decodedTitles[0], decodedTitles[1] >>>;
