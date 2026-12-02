// GIM-06.14: soften the edge of a selection with fractional coverage.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float selection[9];
check(RasterIO.selectShape(3,3,1.0,1.0,1.0,1.0,0,selection),"build a geometric selection");
float result[9];
check(RasterIO.filterSelection(3,3,selection,result,1,2),"filter with a one-pixel radius");
check(Math.fabs(result[0]-1.0/9)<0.00001 && Math.fabs(result[4]-1.0/9)<0.00001,
      "verify the corner and center coverage");
<<< "filtered corner and center",result[0],result[4] >>>;
