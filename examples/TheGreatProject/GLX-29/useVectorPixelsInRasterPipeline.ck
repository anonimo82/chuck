// GLX-29.03: extend vector output by passing pixels to raster processing.
@import "VectorIO";
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(0,0,8,8,0xff0000,1.0),"draw a red square");
int pixels[4096];
check(image.exportPixels(32,32,pixels),"render RGBA pixels");

RasterImage raster,thumb;
check(raster.importPixels(32,32,pixels) && raster.thumbnail(thumb,16,16,1,0),"make a thumbnail in RasterIO");
check(thumb.width()==16 && thumb.pixelAt(2,2,0)==255,"observe the vector shape in the thumbnail");
<<< "thumbnail width",thumb.width() >>>;
