// GIM-11.05: rotate an elongated tip by a quarter turn.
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
check(tip.create(5,1) && tip.fill(255,255,255,255),"create a solid brush tip");
// Each record holds x, y, scale X and Y, angle, opacity, hardness, force, flow, RGB multipliers and scatter.
[3.00,6.00,1.00,1.00,0.00,1.00,1.00,1.00,1.00,1.00,1.00,1.00,0.00,
 11.00,6.00,1.00,1.00,pi/2,1.00,1.00,1.00,1.00,1.00,1.00,1.00,0.00] @=> float dabs[];
check(image.brushDynamics(tip,dabs,42,0,0),"paint two dabs with different settings");
check(image.pixelAt(5,6,3)==255 && image.pixelAt(13,6,3)==0 && image.pixelAt(11,8,3)==255,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(5,6,3),image.pixelAt(13,6,3),image.pixelAt(11,8,3) >>>;
