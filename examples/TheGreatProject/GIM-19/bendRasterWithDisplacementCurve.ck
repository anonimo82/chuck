// GIM-19.10: bend raster columns along a programmable parabolic curve.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

13=>int width;
11=>int height;
int pixels[13*11*4];
for(0=>int y; y<height; y++) {
    for(0=>int x; x<width; x++) {
        (y*width+x)*4=>int i;
        x*17=>pixels[i];
        y*23=>pixels[i+1];
        (x+y)%2*200=>pixels[i+2];
        255=>pixels[i+3];
    }
}
RasterImage image;
check(image.importPixels(width,height,pixels), "create a coordinate grid");
float offsets[13*11*2];
for(0=>int y; y<height; y++) {
    for(0=>int x; x<width; x++) {
        (x-6)/6.0=>float u;
        -3.0*u*u=>offsets[(y*width+x)*2+1];
    }
}
check(image.warpDisplacement(width,height,offsets,1,1), "sample the curved displacement");
check(image.pixelAt(6,5,1)==5*23 && image.pixelAt(0,5,1)==2*23, "anchor the center and curve the outer columns");
<<< "center and outer green", image.pixelAt(6,5,1),image.pixelAt(0,5,1) >>>;
