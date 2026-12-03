// GIM-10.14: generate a polyline of brush coordinates.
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
float stroke[0];
for(0=>int i;i<4;i++) {
    stroke<<(2.0+i*4.0)<<(i%2==0?4.0:10.0);
}
check(image.brushStroke(tip,stroke,1,0.0,1,1,0,0),"paint the stroke");
check(image.pixelAt(2,4,3)==255 && image.pixelAt(14,10,3)==255,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(2,4,3),image.pixelAt(14,10,3) >>>;
