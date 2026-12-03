// GIM-27.11: generate a radial diffraction-like intensity pattern.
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
check(image.paintProcedural(coverage,5,42,40,[0.25,0.25,-2.0,-2.0,3.14,0.0],1.0),"paint the procedural texture");
255=>int minimum;
0=>int maximum;
for(0=>int y;y<16;y++) for(0=>int x;x<16;x++) {
    image.pixelAt(x,y,0)=>int gray;
    if(gray<minimum) gray=>minimum;
    if(gray>maximum) gray=>maximum;
}
check(maximum>minimum,"observe variation across the generated texture");
<<< "minimum and maximum red",minimum,maximum >>>;
