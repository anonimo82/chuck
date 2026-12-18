// GIM-04.01: read a channel from one pixel.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[10,20,30,128,40,50,60,255]),"load two RGBA pixels");
check(image.pixelAt(1,0,1)==50,"read green from the right pixel");
<<< "right pixel green",image.pixelAt(1,0,1) >>>;
