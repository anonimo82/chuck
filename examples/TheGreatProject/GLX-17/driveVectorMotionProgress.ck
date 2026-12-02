// GLX-17.02: advance through a trajectory by normalized arc length.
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

check(image.setMotionPath([0],"M 4 4 L 20 4 L 20 20",me.dir()+"../data/vector-unit-rise.curve",0,16),"bind a right-angle trajectory and progress curve");
check(image.exportPixelsAt(32,32,1.0,pixels),"sample RGBA pixels");
check(pixels[(6*32+22)*4+3]==255 && pixels[(2*32+2)*4+3]==0,"check the sampled location on the trajectory");
<<< "alpha at the expected location",pixels[(6*32+22)*4+3] >>>;
