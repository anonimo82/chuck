// GIM-11.15: reproduce scattered stamps using the same random seed.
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
RasterImage duplicate;
check(duplicate.create(16,16),"allocate a comparison canvas");
[8.00,8.00,1.00,1.00,0.00,1.00,1.00,1.00,1.00,1.00,1.00,1.00,3.00,
 8.00,8.00,1.00,1.00,0.00,1.00,1.00,1.00,1.00,1.00,1.00,1.00,3.00] @=> float dabs[];
check(image.brushDynamics(tip,dabs,123,0,0) && duplicate.brushDynamics(tip,dabs,123,0,0),
      "paint the same dabs with the same seed");
0=>int painted;
for(0=>int y;y<16;y++) for(0=>int x;x<16;x++) {
    check(image.pixelAt(x,y,3)==duplicate.pixelAt(x,y,3),"compare the two scatter patterns");
    if(image.pixelAt(x,y,3)>0) painted++;
}
check(painted>0,"observe visible scattered paint");
<<< "matching canvases with painted pixels",painted >>>;
