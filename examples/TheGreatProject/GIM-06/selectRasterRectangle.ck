// GIM-06.01: create a rectangular selection.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float selection[9];
check(RasterIO.selectShape(3,3,1.0,1.0,1.0,1.0,0,selection),"build a geometric selection");
check(selection[4]==1.0 && selection[0]==0.0,"select only the center pixel");
<<< "center and corner coverage",selection[4],selection[0] >>>;
