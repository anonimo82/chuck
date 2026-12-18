// MXML-IO.08: validate Music Xml Pitch.
@import "../../../tools/multimedia/music/MusicScoreXml.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MusicXMLDocument xml;
string titles[0], diagnostics[0];
check(xml.parse("<score-partwise><part-list><score-part id='P1'><part-name>X</part-name></score-part></part-list><part id='P1'><measure number='1'><note><pitch><step>C</step><alter>oops</alter><octave>4</octave></pitch><duration>1</duration></note></measure></part></score-partwise>"),"parse XML document");
check(MusicScoreXml.read(xml,titles,diagnostics)==null,"reject invalid musical pitch");
<<< "invalid alteration rejected" >>>;
