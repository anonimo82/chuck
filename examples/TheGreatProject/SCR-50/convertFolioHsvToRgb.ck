// SCR-50.02: convert Folio Hsv To Rgb.
@import "../../../tools/multimedia/text/TextFolioImage.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolioImage.rgb(2,[120.0,1.0,1.0]) => int rgb;
check(rgb==0x00ff00,"convert HSV green");
<<< "converted RGB", rgb >>>;
