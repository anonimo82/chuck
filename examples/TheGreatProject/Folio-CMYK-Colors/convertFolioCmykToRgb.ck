// SCR-51.02: convert Folio Cmyk To Rgb.
@import "../../../tools/multimedia/text/TextFolioPalette.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

@(0.25,0.5,0.0,0.2) => vec4 inks;
TextFolioPalette.rgb(inks) => int rgb;
check(rgb>=0,"convert normalized CMYK");
<<< "R G B", (rgb>>16)&255, (rgb>>8)&255, rgb&255 >>>;
