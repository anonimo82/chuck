// SCR-16.02: list Folio Font Families.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(MediaFonts.familyCount()>0,"find installed fonts");
for(0=>int index; index<MediaFonts.familyCount() && index<5; index++) <<< MediaFonts.familyAt(index) >>>;
