// GIM-06.16: snapshot a selection into an independent array.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float selection[9];
check(RasterIO.selectShape(3,3,1.0,1.0,1.0,1.0,0,selection),"build a geometric selection");
float saved[9];
check(RasterIO.copySelection(3,3,selection,saved) &&
      RasterIO.fillSelection(3,3,0.0,selection) && saved[4]==1.0,"preserve selection coverage after clearing the active selection");
<<< "saved center coverage",saved[4] >>>;
