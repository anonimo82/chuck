// GLX-16.02: interpolate the positions of corresponding nodes.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 0 0 L 8 4",0xc05030,1.0),"create the path");
check(image.addPath("M 4 4 L 16 8",0xc05030,1.0),"create the path");

check(image.duplicateShape(0)==1,"allocate a destination path");
check(image.morphPath(1,0,2,0.5) && image.getPath(1)=="M 2 2 L 12 6","verify the interpolated path commands");
<<< "halfway path",image.getPath(1) >>>;
