// GLX-12.05: offset a contour with a miter limit.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 4 8 L 28 8 L 28 24 L 4 24 Z",0xc05030,1.0),"create the path");
image.getPath(0)=>string original;
check(image.offsetPath(0,2,4,16) && image.getPath(0)!=original,"change the contour geometry");
<<< "SVG path",image.getPath(0) >>>;
