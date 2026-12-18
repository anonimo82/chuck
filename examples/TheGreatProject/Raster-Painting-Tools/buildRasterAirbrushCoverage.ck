// GIM-10.03: build coverage through repeated low-opacity dabs.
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
check(image.brushStroke(tip,[8.0,8.0],1,0.0,0.2,1,0,0),"paint the stroke");
image.pixelAt(8,8,3)=>int firstAlpha;
repeat(3) {
    check(image.brushStroke(tip,[8.0,8.0],1,0.0,0.2,1,0,0),"paint the stroke");
}
check(firstAlpha>0 && image.pixelAt(8,8,3)>firstAlpha && image.pixelAt(8,8,3)<255,"verify the painted pixels");
<<< "sampled pixel values",firstAlpha,image.pixelAt(8,8,3) >>>;
