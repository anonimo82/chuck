// GIM-34.05: list installed font families available to raster text.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


MediaFonts.familyCount()=>int count;
check(count>0,"enumerate the Pango font families");
<<< "installed font family count",count >>>;
for(0=>int i;i<count && i<5;i++) {
    MediaFonts.familyAt(i)=>string family;
    check(family!="","read the installed family name");
    <<< family >>>;
}
