// GIM-06.07: clear an existing selection.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float selection[9];
check(RasterIO.selectShape(3,3,1.0,1.0,1.0,1.0,0,selection),"build a geometric selection");
check(RasterIO.fillSelection(3,3,0.0,selection) && selection[4]==0.0,"deselect the center pixel");
<<< "center coverage after clearing",selection[4] >>>;
