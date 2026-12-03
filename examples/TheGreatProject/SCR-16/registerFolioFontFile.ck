// SCR-16.01: register Folio Font File.
// Arguments: input.ttf.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply a local font file");
check(MediaFonts.loadFile(me.arg(0)),"register font in the current Pango font map");
<<< "families available after registration", MediaFonts.familyCount() >>>;
