// GLX-04.04: reverse the direction of an open path.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 0 0 L 8 0 L 8 8",0xc05030,1.0),"create the path");
check(image.reversePath(0) && image.getPath(0)=="M 8 8 L 8 0 L 0 0","start at the former endpoint");
<<< "SVG path",image.getPath(0) >>>;
