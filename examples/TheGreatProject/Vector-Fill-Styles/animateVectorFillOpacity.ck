// GLX-08.07: animate the fill alpha.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(4,4,24,24,0xc05030,1.0),"create a rectangle");
int pixels[4096];
check(image.setNodeCurve([0],9,me.dir()+"../data/vector-unit-rise.curve"),"animate fill alpha from zero to one");
check(image.exportPixelsAt(32,32,1.0,pixels),"sample halfway through the fade");
check(pixels[(16*32+16)*4+3]>=127 && pixels[(16*32+16)*4+3]<=128,"read the interpolated fill alpha");
<<< "alpha halfway through the fade",pixels[(16*32+16)*4+3] >>>;
