// GIM-11.13: derive tip angle from the direction of each stroke segment.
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
Math.atan2(0.0,1.0)=>float horizontal;
Math.atan2(1.0,0.0)=>float vertical;
[3.00,6.00,2.00,0.50,horizontal,1.00,1.00,1.00,1.00,1.00,1.00,1.00,0.00,
 11.00,6.00,2.00,0.50,vertical,1.00,1.00,1.00,1.00,1.00,1.00,1.00,0.00] @=> float dabs[];
check(image.brushDynamics(tip,dabs,42,0,0),"apply the computed brush dynamics");
check(image.pixelAt(5,6,3)==255 && image.pixelAt(11,8,3)==255 && image.pixelAt(13,6,3)==0,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(5,6,3),image.pixelAt(11,8,3),image.pixelAt(13,6,3) >>>;
