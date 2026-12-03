// GLX-04.03: split a cubic segment into two cubics.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 0 0 C 0 8 8 8 8 0",0xc05030,1.0),"create the path");
check(image.splitPathSegment(0,0,0,0.5) &&
      image.pathSegments(0,0)==2,"split the cubic at t = 0.5");
<<< "SVG path",image.getPath(0) >>>;
