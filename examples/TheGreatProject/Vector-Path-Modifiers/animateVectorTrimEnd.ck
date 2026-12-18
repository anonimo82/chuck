// GLX-12.08: animate the visible length of a line.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 4 16 L 28 16",0xc05030,1.0),"create the path");
int pixels[4096];
check(image.setShapeStroke(0,0xc05030,1.0,2.0),"add a visible stroke");
check(image.setPathModifiers([0],[0.0,0.0,0.25,0.0,16.0]) &&
      image.setModifierCurve([0],0,1,me.dir()+"../data/vector-trim-end.curve"),"animate the trim end fraction");
check(image.exportPixelsAt(32,32,1.0,pixels),"sample RGBA pixels");
check(pixels[(16*32+24)*4+3]==0,"keep the far end outside the halfway trim");
check(image.exportPixelsAt(32,32,2.0,pixels),"sample RGBA pixels");
check(pixels[(16*32+24)*4+3]==255,"paint the far end when fully extended");
<<< "alpha at the far end after the trim opens",pixels[(16*32+24)*4+3] >>>;
