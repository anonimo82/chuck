// SCR-20.01: raise Folio Superscript.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
TextDocument doc;
check(style.script(1)==1,"set glyph styling");
check(doc.addParagraph("x2",style),"lay out styled text");
int rgba[96*64*4];
check(doc.exportPixels(96,64,-1,rgba),"render styled text to RGBA");
int painted;
for(0=>int idx; idx<rgba.size(); 4+=>idx) if(rgba[idx+3]) painted++;
<<< "painted pixels", painted >>>;
