// GIM-10.07: draw a line between two raster coordinates.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(16,16),"create a transparent canvas");
check(image.line(2,2,12,12,80,20,200,255),"draw a diagonal line");
check(image.pixelAt(8,8,2)==200 && image.pixelAt(8,9,3)==0,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(8,8,2),image.pixelAt(8,9,3) >>>;
