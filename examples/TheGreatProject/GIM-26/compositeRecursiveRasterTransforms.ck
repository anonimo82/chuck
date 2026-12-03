// GIM-26.05: composite all stages of a repeated affine transformation.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(12,12) && image.fill(100,110,120,255),"prepare an opaque canvas");
check(image.fillRect(2,2,4,8,210,90,30,255) &&
      image.fillRect(8,3,3,5,20,40,200,255),"paint an asymmetric color study");
RasterImage original;
check(original.copyFrom(image,0),"retain the reference image");
check(image.recursiveComposite(12,12,3,[1.15,0.0,1.0,0.0,1.15,-0.5],0.6,1,0),"apply the inverse coordinate map");
check(image.width()==12 && image.height()==12,"keep the requested dimensions");
0=>int changed;
for(0=>int y;y<12;y++) for(0=>int x;x<12;x++)
    if(image.pixelAt(x,y,0)!=original.pixelAt(x,y,0) ||
       image.pixelAt(x,y,3)!=original.pixelAt(x,y,3)) changed++;
check(changed>0,"observe changed red or alpha samples");
<<< "changed pixel samples",changed >>>;
