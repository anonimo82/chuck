// GIM-10.09: draw a filled circle.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(16,16),"create a transparent canvas");
check(image.fillCircle(8,8,4,80,20,200,255),"paint a radius-four circle");
check(image.pixelAt(8,8,3)==255 && image.pixelAt(12,12,3)==0,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(8,8,3),image.pixelAt(12,12,3) >>>;
