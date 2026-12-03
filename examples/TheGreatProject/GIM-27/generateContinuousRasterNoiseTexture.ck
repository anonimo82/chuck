// GIM-27.14: generate smooth periodic noise for repeating textures.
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

check(image.paintProcedural(coverage,8,42,20,[0.25,0.25,0.3,0.2,2.0,2.0],1.0),"generate a periodic two-unit gradient-noise blend");
check(image.pixelAt(1,3,0)==image.pixelAt(9,3,0),"check equal samples separated by one horizontal period");
255=>int minimum;
0=>int maximum;
for(0=>int y;y<16;y++) for(0=>int x;x<16;x++) {
    image.pixelAt(x,y,0)=>int gray;
    if(gray<minimum) gray=>minimum;
    if(gray>maximum) gray=>maximum;
}
check(maximum>minimum,"observe variation across the generated texture");
<<< "minimum and maximum red",minimum,maximum >>>;
