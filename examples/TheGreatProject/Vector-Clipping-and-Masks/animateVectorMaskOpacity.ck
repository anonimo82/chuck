// GLX-11.06: animate the opacity of a vector alpha mask.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(0,0,32,32,0xc05030,1.0),"create a rectangle");
int pixels[4096];
"M 0 0 L 16 0 L 16 32 L 0 32 Z" => string silhouette;
check(image.setPathMask(0,1,silhouette,0xffffff,1.0),"assign the mask");
check(image.setMaskCurve([0],0,me.dir()+"../data/vector-unit-rise.curve"),"animate mask opacity");
check(image.exportPixelsAt(32,32,1.0,pixels) && pixels[(8*32+8)*4+3]>=127 && pixels[(8*32+8)*4+3]<=128 && pixels[(8*32+24)*4+3]==0,
      "sample the half-opacity mask");
<<< "mask alpha at one second",pixels[(8*32+8)*4+3] >>>;
