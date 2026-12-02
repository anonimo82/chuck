// MXML-IO.06: parse Music Xml In Memory.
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
string diagnostics[0], titles[0];
check(MusicScoreXml.write(score,xml,1,titles,diagnostics),"build MusicXML document");
MusicXMLDocument restored;
check(restored.parse(xml.xml()),"parse the generated string");
<<< "root name", restored.name(0) >>>;
