// GIM-06.05: flood-select only the region connected to the seed.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[255,0,0,255,0,0,0,255,255,0,0,255]),"load two separated red pixels");
float coverage[3];
check(image.selectContiguous(0,0,0,0,coverage) &&
      coverage[0]==1 && coverage[2]==0,"stop at the black separator");
<<< "seed and disconnected pixel coverage",coverage[0],coverage[2] >>>;
