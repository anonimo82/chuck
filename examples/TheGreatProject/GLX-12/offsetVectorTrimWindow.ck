// GLX-12.03: shift a trim window along an open path.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 4 8 L 24 8",0xc05030,1.0),"create the path");
check(image.trimPath(0,0.0,0.25,0.5,16),"trim the line");
check(image.getPath(0)=="M 14 8 L 19 8","verify the segment endpoints");
<<< "SVG path",image.getPath(0) >>>;
