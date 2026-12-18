// GLX-21.05: move and resize the placed raster image.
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
check(image.setImageRect(0,16,12,10,8),"move and resize the PNG placement");
int pixels[4096];
check(image.exportPixelsAt(32,32,0.0,pixels),"sample RGBA pixels");
check(pixels[(16*32+20)*4+3]==255 && pixels[(8*32+8)*4+3]==0,"render at the new location");
<<< "alpha at the new and previous locations",pixels[(16*32+20)*4+3],pixels[(8*32+8)*4+3] >>>;
