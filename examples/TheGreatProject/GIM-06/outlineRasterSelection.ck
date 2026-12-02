// GIM-06.15: extract a one-pixel internal contour.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float selection[9];
check(RasterIO.fillSelection(3,3,1.0,selection),"start with full coverage");
float result[9];
check(RasterIO.filterSelection(3,3,selection,result,1,3),"filter with a one-pixel radius");
check(Math.fabs(result[0]-1.0)<0.00001 && Math.fabs(result[4]-0.0)<0.00001,
      "verify the corner and center coverage");
<<< "filtered corner and center",result[0],result[4] >>>;
