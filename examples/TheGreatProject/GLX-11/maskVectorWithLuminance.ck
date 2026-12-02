// GLX-11.03: use mask luminance to control visibility.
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
check(image.setPathMask(0,2,silhouette,0x000000,1.0),"assign the mask");
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
pixels[(8*32+8)*4+3]=>int blackAlpha;
check(image.setPathMask(0,2,silhouette,0xffffff,1.0),"assign the mask");
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(blackAlpha==0 && pixels[(8*32+8)*4+3]==255,"compare black and white masks at the same opacity");
<<< "alpha with black and white masks",blackAlpha,pixels[(8*32+8)*4+3] >>>;
