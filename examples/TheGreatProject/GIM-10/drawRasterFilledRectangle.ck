// GIM-10.08: fill a rectangular region of pixels.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(16,16),"create a transparent canvas");
check(image.fillRect(2,3,8,4,80,20,200,255),"fill the rectangle");
check(image.pixelAt(8,4,3)==255 && image.pixelAt(8,7,3)==0,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(8,4,3),image.pixelAt(8,7,3) >>>;
