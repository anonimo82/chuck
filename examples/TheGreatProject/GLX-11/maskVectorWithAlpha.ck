// GLX-11.02: apply the mask path opacity to the artwork.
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
check(image.setPathMask(0,1,silhouette,0x000000,0.5),"assign the mask");
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(8*32+8)*4+3]>=127 && pixels[(8*32+8)*4+3]<=128 && pixels[(8*32+24)*4+3]==0,"retain half alpha inside the path");
<<< "alpha inside and outside the mask",pixels[(8*32+8)*4+3],pixels[(8*32+24)*4+3] >>>;
