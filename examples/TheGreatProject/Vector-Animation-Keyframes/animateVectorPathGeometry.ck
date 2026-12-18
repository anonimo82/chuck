// GLX-14.09: animate geometry between compatible paths.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 4 4 L 12 4 L 12 12 L 4 12 Z",0xc05030,1.0),"create the path");
int pixels[4096];

check(image.setPathMorphCurve([0],"M 4 4 L 24 4 L 24 12 L 4 12 Z",me.dir()+"../data/vector-unit-rise.curve"),"animate the right two path nodes");
check(image.exportPixelsAt(32,32,1.0,pixels),"sample RGBA pixels");
check(pixels[(8*32+16)*4+3]==255 && pixels[(8*32+20)*4+3]==0,"sample the halfway geometry");
<<< "alpha inside and outside the interpolated shape",pixels[(8*32+16)*4+3],pixels[(8*32+20)*4+3] >>>;
