// GLX-14.10: render a frame at an arbitrary time.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(1,1,4,4,0xc05030,1.0),"create the source rectangle");
int pixels[4096];

check(image.setNodeCurve([0],0,me.dir()+"../data/vector-motion.curve"),"attach a translation curve");
check(image.exportPixelsAt(32,32,0.75,pixels),"sample RGBA pixels");
check(pixels[(2*32+14)*4+3]==255 && pixels[(2*32+2)*4+3]==0,"sample three quarters of the motion");
<<< "alpha at x = 14 at 0.75 seconds",pixels[(2*32+14)*4+3] >>>;
