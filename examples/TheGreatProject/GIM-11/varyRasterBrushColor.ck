// GIM-11.10: tint two dabs using different RGB multipliers.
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
// Each record holds x, y, scale X and Y, angle, opacity, hardness, force, flow, RGB multipliers and scatter.
[3.00,6.00,1.00,1.00,0.00,1.00,1.00,1.00,1.00,1.00,0.00,0.00,0.00,
 11.00,6.00,1.00,1.00,0.00,1.00,1.00,1.00,1.00,0.00,0.00,1.00,0.00] @=> float dabs[];
check(image.brushDynamics(tip,dabs,42,0,0),"paint two dabs with different settings");
check(image.pixelAt(3,6,0)==255 && image.pixelAt(11,6,2)==255 && image.pixelAt(11,6,0)==0,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(3,6,0),image.pixelAt(11,6,2) >>>;
