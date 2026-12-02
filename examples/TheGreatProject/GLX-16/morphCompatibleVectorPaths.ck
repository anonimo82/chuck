// GLX-16.01: interpolate between compatible closed paths.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 0 0 L 12 0 L 12 12 Z",0xc05030,1.0),"create the path");
check(image.addPath("M 0 0 L 20 0 L 20 20 Z",0xc05030,1.0),"create the path");

check(image.duplicateShape(0)==1,"allocate a destination path");
check(image.morphPath(1,0,2,0.5) && image.getPath(1)=="M 0 0 L 16 0 L 16 16 Z","verify the interpolated path commands");
<<< "halfway path",image.getPath(1) >>>;
