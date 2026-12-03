// GIM-24.11: apply LIC-style integration along image isophotes.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(12,12) && image.fill(100,110,120,255),"prepare an opaque canvas");
float coverage[144];
check(RasterIO.fillSelection(12,12,1.0,coverage),"select all pixels");
check(image.fillRect(2,2,4,8,210,90,30,255) &&
      image.fillRect(8,3,3,5,20,40,200,255),"paint an asymmetric color study");
RasterImage original;
check(original.copyFrom(image,0),"retain the reference image");
check(image.stylizeRaster(coverage,3,4,2,42,[0.75,0.5],1.0),"apply the selected artistic effect");
0=>int changed;
for(0=>int y;y<12;y++) for(0=>int x;x<12;x++)
    if(image.pixelAt(x,y,0)!=original.pixelAt(x,y,0) ||
       image.pixelAt(x,y,3)!=original.pixelAt(x,y,3)) changed++;
check(changed>0,"observe changed red or alpha samples");
<<< "changed pixel samples",changed >>>;
