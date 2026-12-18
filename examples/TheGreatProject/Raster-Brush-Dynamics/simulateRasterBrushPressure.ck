// GIM-11.12: map simulated pressure to dab force.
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
[0.2,0.9] @=> float pressure[];
[3.00,6.00,1.00,1.00,0.00,1.00,1.00,pressure[0],1.00,1.00,1.00,1.00,0.00,
 11.00,6.00,1.00,1.00,0.00,1.00,1.00,pressure[1],1.00,1.00,1.00,1.00,0.00] @=> float dabs[];
check(image.brushDynamics(tip,dabs,42,0,0),"apply the computed brush dynamics");
check(image.pixelAt(3,6,3)<image.pixelAt(11,6,3),"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(3,6,3),image.pixelAt(11,6,3) >>>;
