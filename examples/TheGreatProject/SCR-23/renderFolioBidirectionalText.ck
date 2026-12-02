// SCR-23.02: render Folio Bidirectional Text.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextDocument doc;
TextStyle style;
TextParagraphStyle paragraph;
check(doc.addParagraph("One short paragraph",style),"insert text");
check(doc.setParagraphText(0,"العربية abc") && paragraph.direction(2)==2,"set paragraph text and shaping properties");
check(doc.setParagraphLayout(0,paragraph),"apply paragraph settings");
int rgba[200*80*4];
check(doc.exportPixels(200,80,-1,rgba),"shape and render text");
int ink;
for(3=>int index; index<rgba.size(); 4+=>index) if(rgba[index]) ink++;
check(ink>0,"verify visible glyphs");
<<< "logical text and painted pixels", doc.paragraphText(0), ink >>>;
