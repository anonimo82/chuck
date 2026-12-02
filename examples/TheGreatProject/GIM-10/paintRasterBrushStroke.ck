// GIM-10.02: paint a broader brush stroke.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(16,16),"create a transparent canvas");
RasterImage tip;
check(tip.create(3,3) && tip.fill(255,255,255,255),"create a solid brush tip");
check(image.brushStroke(tip,[2.0,4.0,12.0,4.0],1,0.0,1,1,0,0),"paint the stroke");
check(image.pixelAt(8,5,3)==255 && image.pixelAt(8,6,3)==0,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(8,5,3),image.pixelAt(8,6,3) >>>;
