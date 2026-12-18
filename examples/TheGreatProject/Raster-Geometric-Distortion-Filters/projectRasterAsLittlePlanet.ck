// GIM-19.14: sample equirectangular pixels in a stereographic little-planet projection.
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
check(image.distortOptics(3,[6.0,5.0,5.0,1.1],1,1), "apply the inverse warp");
0=>int moved;
for(0=>int y; y<height; y++) {
    for(0=>int x; x<width; x++) {
        (y*width+x)*4=>int i;
        if(image.pixelAt(x,y,0)!=pixels[i] || image.pixelAt(x,y,1)!=pixels[i+1]) moved++;
    }
}
check(moved>0 && image.width()==width && image.height()==height, "remap coordinates within the same canvas");
<<< "remapped pixels", moved >>>;
