// GIM-10.04: paint with a supersampled elliptical nib.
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
check(tip.createInkTip(5,3,20,40,80,0),"create an elliptical ink tip");
check(image.brushStroke(tip,[8.0,8.0],1,0.0,1,1,0,0),"paint the stroke");
check(image.pixelAt(8,8,2)==80 && image.pixelAt(8,8,3)==255,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(8,8,2),image.pixelAt(8,8,3) >>>;
