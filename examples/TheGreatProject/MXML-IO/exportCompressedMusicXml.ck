// MXML-IO.04: export Compressed Music Xml.
// Arguments: new.mxl.
@import "../../../tools/multimedia/music/MusicScoreXml.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"Supply the filename listed in the header");

MusicScore score;
score.part("P1","Piano",1) @=> ScorePart part;
part.measure("1") @=> ScoreMeasure measure;
ScoreNote note;
check(note.pitch(0,4,0,"") && measure.add(note,1,1,@(0,1),@(1,1),0)==0,"insert C4");
MusicXMLDocument xml;
string diagnostics[0], titles[0];
check(MusicScoreXml.write(score,xml,1,titles,diagnostics),"build MusicXML document");
check(xml.save(me.arg(0)),"save score");
<<< "saved", me.arg(0) >>>;
