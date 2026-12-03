// GIM-21.08: reuse a seed to reproduce raster noise and compare a different seed.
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

RasterImage repeatImage, otherImage;
check(repeatImage.copyFrom(image,0) && otherImage.copyFrom(image,0), "copy the source twice");
[0.4,0.4,0.4] @=> float amplitudes[];
check(image.disturbNoise(coverage,0,42,1,1.0,1.0,amplitudes) &&
      repeatImage.disturbNoise(coverage,0,42,1,1.0,1.0,amplitudes) &&
      otherImage.disturbNoise(coverage,0,43,1,1.0,1.0,amplitudes), "compare two noise seeds");

0=>int differences;
for(0=>int y; y<height; y++) {
    for(0=>int x; x<width; x++) {
        check(image.pixelAt(x,y,0)==repeatImage.pixelAt(x,y,0), "repeat the red noise samples");
        if(image.pixelAt(x,y,0)!=otherImage.pixelAt(x,y,0)) differences++;
    }
}
check(differences>0, "change the noise by changing its seed");
<<< "samples changed by the other seed", differences >>>;
