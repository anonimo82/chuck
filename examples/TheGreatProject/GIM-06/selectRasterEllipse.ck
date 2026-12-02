// GIM-06.02: create an elliptical selection.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float coverage[25];
check(RasterIO.selectShape(5,5,0.0,0.0,5.0,5.0,1,coverage) &&
      coverage[12]==1.0 && coverage[0]==0.0,"include the center and exclude the corner");
<<< "ellipse center and corner",coverage[12],coverage[0] >>>;
