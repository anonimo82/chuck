// SCR-12.02: make Folio Type Grid.
@import "../../../tools/multimedia/text/TextFolioLayout.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaGeometry guides;
TextStyle style;
check(TextFolioLayout.typeGrid(guides,style,4,4,1,3),"build a grid with em subdivisions");
<<< "typographic snap at x=6", guides.snap(0,6) >>>;
