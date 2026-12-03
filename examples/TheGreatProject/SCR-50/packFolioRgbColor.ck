// SCR-50.01: pack Folio Rgb Color.
@import "../../../tools/multimedia/text/TextFolioImage.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
(0x40<<16)|(0x80<<8)|0xff => int rgb;
style.color(rgb);
<<< "packed RGB used by the text style", style.color() >>>;
