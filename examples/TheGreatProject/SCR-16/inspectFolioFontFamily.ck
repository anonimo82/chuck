// SCR-16.04: inspect Folio Font Family.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(MediaFonts.familyCount()>0,"find installed fonts");
MediaFonts.familyAt(0) => string family;
<<< "first available family and face", family, MediaFonts.faceAt(family,0) >>>;
