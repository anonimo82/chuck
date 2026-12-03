// GIM-07.07: move one handle of a cubic Bézier segment.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage pathImage;
check(pathImage.create(8,8),"create the path canvas");
check(pathImage.addPath("M 1 5 C 1 1 7 1 7 5",0xc05030,1.0),"create the path geometry");

check(pathImage.setPathTangent(0,0,0,1,2,2) &&
      pathImage.getPath(0)=="M 1 5 C 2 2 7 1 7 5","update the first outgoing handle");
<<< "SVG path",pathImage.getPath(0) >>>;
