// GIM-01.03: release the current image buffer.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(4,3),"create a loaded image");
image.clear();
check(!image.loaded(),"release the raster buffer");
<<< "loaded after clear",image.loaded() >>>;
