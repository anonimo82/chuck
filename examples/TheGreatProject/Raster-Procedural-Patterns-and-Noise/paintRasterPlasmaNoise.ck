// GIM-27.05: sum six octaves of gradient noise for a plasma-like texture.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(16,16) && image.fill(100,110,120,255),"prepare an opaque canvas");
float coverage[256];
check(RasterIO.fillSelection(16,16,1.0,coverage),"select all pixels");
check(image.paintNoise(coverage,4,42,6,[0.24,0.24,0.3,0.5,0.00],1.0),"generate the noise texture");
255=>int minimum;
0=>int maximum;
for(0=>int y;y<16;y++) for(0=>int x;x<16;x++) {
    image.pixelAt(x,y,0)=>int gray;
    if(gray<minimum) gray=>minimum;
    if(gray>maximum) gray=>maximum;
}
check(maximum>minimum,"observe variation across the generated texture");
<<< "minimum and maximum red",minimum,maximum >>>;
