// GLX-16.03: interpolate cubic control points.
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
check(image.addPath("M 0 0 C 4 12 12 12 8 0",0xc05030,1.0),"create the path");

check(image.duplicateShape(0)==1,"allocate a destination path");
check(image.morphPath(1,0,2,0.5) && image.getPath(1)=="M 0 0 C 2 10 10 10 8 0","verify the interpolated path commands");
<<< "halfway path",image.getPath(1) >>>;
