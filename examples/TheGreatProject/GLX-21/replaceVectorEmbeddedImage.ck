// GLX-21.04: replace embedded pixels and keep their placement.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.importEmbeddedPng(me.dir()+"../data/vector-swatch.png",4,4,12,12),"import the PNG swatch");
check(image.replaceEmbeddedImage(0,2,2,[0,0,255,255,0,0,255,255,0,0,255,255,0,0,255,255]),"replace the swatch with a blue image");
float placement[4];
check(image.getImageRect(0,placement) && placement[0]==4 && placement[2]==12,"preserve the placement rectangle");
int pixels[4096];
check(image.exportPixelsAt(32,32,0.0,pixels),"sample RGBA pixels");
check(pixels[(8*32+8)*4+2]==255,"observe the replacement blue pixels");
<<< "image width and blue channel",placement[2],pixels[(8*32+8)*4+2] >>>;
