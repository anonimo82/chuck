// GIM-26.08: blend opposite edge samples for seamless repetition.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[255,0,0,255,0,255,0,255,0,0,255,255]),"prepare red, green and blue source pixels");

check(image.advancedRemap(3,1,4,1,42,[0.5,0.0,0.0,0.0,0.0,0.0],0,2),"blend matching edge positions");
check(image.pixelAt(0,0,0)==image.pixelAt(2,0,0) &&
      image.pixelAt(0,0,2)==image.pixelAt(2,0,2),"check color continuity across the horizontal seam");
<<< "red and blue along the seam",image.pixelAt(0,0,0),image.pixelAt(0,0,2) >>>;
