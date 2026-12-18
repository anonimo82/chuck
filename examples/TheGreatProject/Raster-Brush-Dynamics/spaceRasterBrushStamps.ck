// GIM-11.07: use stamp spacing to leave gaps along a stroke.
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
check(tip.create(1,1) && tip.fill(255,255,255,255),"create a solid brush tip");
check(image.brushStroke(tip,[3.0,6.0,12.0,6.0],1,0.0,1,3,0,0),"paint the stroke");
check(image.pixelAt(3,6,3)==255 && image.pixelAt(4,6,3)==0 && image.pixelAt(6,6,3)==255,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(3,6,3),image.pixelAt(4,6,3),image.pixelAt(6,6,3) >>>;
