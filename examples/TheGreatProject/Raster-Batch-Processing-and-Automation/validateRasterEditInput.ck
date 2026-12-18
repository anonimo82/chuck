// GIM-35.06: validate pixel arrays and preserve the original raster on failure.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage image;
check(image.importPixels(1,1,[50,100,150,255]),"load a valid one-pixel image");
check(!image.importPixels(1,1,[300,100,150,255]),"reject an out-of-range byte");
check(image.width()==1 && image.pixelAt(0,0,0)==50,"keep the last valid buffer after validation fails");
<<< "retained red value",image.pixelAt(0,0,0) >>>;
