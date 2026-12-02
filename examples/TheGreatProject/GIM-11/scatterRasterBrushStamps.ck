// GIM-11.08: scatter stamps about a nominal brush position.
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
float dabs[0];
repeat(8) {
    [8.00,8.00,1.00,1.00,0.00,1.00,1.00,1.00,1.00,1.00,1.00,1.00,3.00] @=> float dab[];
    for(auto value : dab) dabs<<value;
}
check(image.brushDynamics(tip,dabs,123,0,0),"scatter eight stamps with a three-pixel radius per axis");
0=>int painted;
for(0=>int y;y<16;y++) for(0=>int x;x<16;x++)
    if(image.pixelAt(x,y,3)>0) painted++;
check(painted>1,"spread the nominally coincident dabs");
<<< "distinct painted pixels",painted >>>;
