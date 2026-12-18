// GLX-09.08: animate stroke width from two to ten units.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addLine(6,16,24,16,2,0xc05030,1.0),"create a horizontal line");
int pixels[4096];
check(image.setNodeCurve([0],14,me.dir()+"../data/vector-stroke-width.curve"),"animate width");
check(image.exportPixelsAt(32,32,0.0,pixels) && pixels[(18*32+16)*4+3]==0,"sample outside the thin stroke");
check(image.exportPixelsAt(32,32,1.0,pixels) && pixels[(18*32+16)*4+3]==255,"sample inside the wider stroke");
<<< "alpha on the widened stroke",pixels[(18*32+16)*4+3] >>>;
