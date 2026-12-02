// GLX-11.04: keep the area outside a mask path.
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
check(image.invertPathMask(0),"invert the path clip");
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(8*32+8)*4+3]==0 && pixels[(8*32+24)*4+3]==255,"retain the opposite area");
<<< "alpha inside and outside the original clip",pixels[(8*32+8)*4+3],pixels[(8*32+24)*4+3] >>>;
