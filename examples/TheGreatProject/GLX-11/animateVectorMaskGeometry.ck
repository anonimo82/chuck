// GLX-11.05: morph a clip path over time.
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
check(image.setPathMask(0,0,silhouette,0xffffff,1.0),"assign the mask");
check(image.setMaskMorph([0],"M 0 0 L 28 0 L 28 32 L 0 32 Z",me.dir()+"../data/vector-unit-rise.curve"),
      "move matching points to widen the clip");
check(image.exportPixelsAt(32,32,0.0,pixels) && pixels[(8*32+24)*4+3]==0,"start with the narrow clip");
check(image.exportPixelsAt(32,32,2.0,pixels) && pixels[(8*32+24)*4+3]==255,"finish with the wider clip");
<<< "alpha at x = 24 after the morph",pixels[(8*32+24)*4+3] >>>;
