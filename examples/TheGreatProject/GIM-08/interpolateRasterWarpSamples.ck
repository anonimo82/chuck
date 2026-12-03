// GIM-08.13: blend adjacent samples during a raster warp.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[255,0,0,255,0,0,255,255]),"prepare red and blue source pixels");
check(image.warpMatrix(1,1,[1.0,0.0,0.5,0.0,1.0,0.0,0.0,0.0,1.0],1,0),"sample bilinearly halfway between the pixels");
check(image.pixelAt(0,0,0)==128 && image.pixelAt(0,0,2)==128,"verify equal red and blue contributions");
<<< "interpolated red and blue",image.pixelAt(0,0,0),image.pixelAt(0,0,2) >>>;
