// MXML-IO.01: import Music Xml.
// Arguments: input.musicxml.
@import "../../../tools/multimedia/music/MusicScoreXml.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"Supply the filename listed in the header");

MusicXMLDocument xml;
string titles[0], diagnostics[0];
check(xml.load(me.arg(0)),"load score file");
MusicScoreXml.read(xml,titles,diagnostics) @=> MusicScore score;
check(score!=null && score.parts.size()>0,"read parts");
<<< "parts read", score.parts.size() >>>;
