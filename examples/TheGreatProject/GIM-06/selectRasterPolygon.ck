// GIM-06.03: select pixels inside a triangle.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float selection[9];
check(RasterIO.selectPolygon(3,3,[0.0,0.0,3.0,0.0,0.0,3.0],selection) &&
      selection[0]==1.0 && selection[8]==0.0,"test points inside and outside the triangle");
<<< "first and last pixel coverage",selection[0],selection[8] >>>;
