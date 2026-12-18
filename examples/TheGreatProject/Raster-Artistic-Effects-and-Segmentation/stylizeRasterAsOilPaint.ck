// GIM-24.05: replace each pixel with the average color of a dominant local intensity bin.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

8=>int width;
8=>int height;
int pixels[8*8*4];
for(0=>int y; y<height; y++) {
    for(0=>int x; x<width; x++) {
        (y*width+x)*4=>int i;
        20+x*27=>pixels[i];
        20+y*27=>pixels[i+1];
        20+(x+y)%3*70=>pixels[i+2];
        255=>pixels[i+3];
    }
}
RasterImage image;
check(image.importPixels(width,height,pixels), "create a varied source image");
float coverage[64];
check(RasterIO.fillSelection(8,8,1.0,coverage), "select the canvas");
check(image.artisticEffect(coverage,4,2,42,[0.25,0.0,0.0],1.0), "apply the raster stylization");
0=>int changed;
for(0=>int y; y<height; y++) {
    for(0=>int x; x<width; x++) {
        (y*width+x)*4=>int i;
        if(image.pixelAt(x,y,0)!=pixels[i] || image.pixelAt(x,y,1)!=pixels[i+1] ||
           image.pixelAt(x,y,2)!=pixels[i+2]) changed++;
        check(image.pixelAt(x,y,3)==255, "preserve alpha");
    }
}
check(changed>0, "change the source colors");
<<< "changed pixels", changed >>>;
