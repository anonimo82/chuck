// GIM-26.01: reverse a row using absolute source coordinates.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[255,0,0,255,0,255,0,255,0,0,255,255]),"prepare red, green and blue source pixels");

check(image.mapCoordinates(3,1,[2.0,0.0,1.0,0.0,0.0,0.0],0,0,0),"map each output pixel to an explicit source position");
check(image.pixelAt(0,0,2)==255 && image.pixelAt(2,0,0)==255,"verify the reversed color order");
<<< "blue at the left and red at the right",image.pixelAt(0,0,2),image.pixelAt(2,0,0) >>>;
