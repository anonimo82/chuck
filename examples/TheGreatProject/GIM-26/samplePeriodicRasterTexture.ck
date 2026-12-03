// GIM-26.07: repeat a source row with periodic UV coordinates.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[255,0,0,255,0,255,0,255,0,0,255,255]),"prepare red, green and blue source pixels");

check(image.projectTexture(9,1,5,[0.0,0.0,3.0,1.0],0,2),"sample three repeated spans with wrapped coordinates");
for(0=>int k;k<3;k++) {
    check(image.pixelAt(k,0,0)==image.pixelAt(k+3,0,0) &&
          image.pixelAt(k,0,2)==image.pixelAt(k+6,0,2),"compare corresponding texture samples");
}
<<< "periodic output width",image.width() >>>;
