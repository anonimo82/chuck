// GLX-11.01: clip vector artwork to a path.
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
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(8*32+8)*4+3]==255 && pixels[(8*32+24)*4+3]==0,"retain only pixels inside the path");
<<< "alpha inside and outside the clip",pixels[(8*32+8)*4+3],pixels[(8*32+24)*4+3] >>>;
