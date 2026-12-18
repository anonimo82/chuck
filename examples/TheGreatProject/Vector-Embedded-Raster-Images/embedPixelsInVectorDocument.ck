// GLX-21.03: embed RGBA pixels directly into a vector document.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addEmbeddedImage(2,2,[255,0,0,255,255,0,0,255,255,0,0,255,255,0,0,255],4,4,12,12),"embed red pixels directly");
int pixels[4096];
check(image.exportPixelsAt(32,32,0.0,pixels),"sample RGBA pixels");
check(pixels[(8*32+8)*4+0]==255 && pixels[(8*32+8)*4+3]==255,"render the embedded red swatch");
<<< "embedded red and alpha",pixels[(8*32+8)*4+0],pixels[(8*32+8)*4+3] >>>;
