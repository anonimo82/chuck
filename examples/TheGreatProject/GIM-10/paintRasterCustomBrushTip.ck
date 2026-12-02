// GIM-10.15: stamp an asymmetric custom two-color brush.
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
check(tip.importPixels(3,1,[255,0,0,255,0,0,0,0,0,0,255,255]),"build a two-color brush with a clear center");
check(image.brushStroke(tip,[8.0,8.0],1,0.0,1,1,0,0),"paint the stroke");
check(image.pixelAt(7,8,0)==255 && image.pixelAt(8,8,3)==0 && image.pixelAt(9,8,2)==255,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(7,8,0),image.pixelAt(8,8,3),image.pixelAt(9,8,2) >>>;
