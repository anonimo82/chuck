// GIM-07.05: insert a point into a straight path segment.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage pathImage;
check(pathImage.create(8,8),"create the path canvas");
check(pathImage.addPath("M 1 2 L 7 2",0xc05030,1.0),"create the path geometry");

check(pathImage.splitPathSegment(0,0,0,0.5) &&
      pathImage.getPath(0)=="M 1 2 L 4 2 L 7 2","split at the midpoint");
<<< "SVG path",pathImage.getPath(0) >>>;
