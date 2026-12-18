// SCR-56.04: reuse Folio Swatches.
@import "../../../tools/multimedia/text/TextFolioPalette.ck";
@import "../../../tools/multimedia/text/FolioGraphics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolioPalette palette;
check(palette.set("Accent",0x335577),"define one color for multiple graphics");
FolioGraphics.diagram(["Read","Write"],palette.color("Accent")) @=> VectorImage diagram;
FolioGraphics.bars([1.0,2.0],palette.color("Accent")) @=> VectorImage chart;
check(diagram!=null && chart!=null,"build graphics with the same swatch");
<<< "both graphics use RGB", palette.color("Accent") >>>;
