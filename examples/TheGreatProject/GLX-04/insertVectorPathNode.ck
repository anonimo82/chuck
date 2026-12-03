// GLX-04.01: insert a point into a line segment.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 0 0 L 16 0",0xc05030,1.0),"create the path");
check(image.splitPathSegment(0,0,0,0.25),"insert a point one quarter along the line");
check(image.getPath(0)=="M 0 0 L 4 0 L 16 0","position the inserted node");
<<< "SVG path",image.getPath(0) >>>;
