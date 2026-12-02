// GIM-06.04: select matching pixels even when disconnected.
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
check(image.selectColor(255,0,0,255,0,coverage) &&
      coverage[0]==1 && coverage[1]==0 && coverage[2]==1,"select both red pixels");
<<< "color selection coverage",coverage[0],coverage[1],coverage[2] >>>;
