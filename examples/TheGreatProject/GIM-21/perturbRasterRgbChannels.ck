// GIM-21.01: perturb the RGB channels of a raster with independent seeded noise.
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
check(image.disturbNoise(coverage,0,42,2,1.0,1.0,[0.25,0.15,0.10]), "apply the seeded raster noise");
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
