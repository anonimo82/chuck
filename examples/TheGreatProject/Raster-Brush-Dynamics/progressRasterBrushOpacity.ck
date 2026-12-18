// GIM-11.14: increase opacity with normalized stroke progress.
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
float dabs[0];
for(0=>int i;i<3;i++) {
    i/2.0=>float progress;
    [3.0+4.0*i,6.00,1.00,1.00,0.00,0.25+0.75*progress,1.00,1.00,1.00,1.00,1.00,1.00,0.00] @=> float dab[];
    for(auto value : dab) dabs<<value;
}
check(image.brushDynamics(tip,dabs,42,0,0),"apply the computed brush dynamics");
check(image.pixelAt(3,6,3)<image.pixelAt(7,6,3) && image.pixelAt(7,6,3)<image.pixelAt(11,6,3),"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(3,6,3),image.pixelAt(7,6,3),image.pixelAt(11,6,3) >>>;
