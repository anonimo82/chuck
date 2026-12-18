// GIM-12.03: recolor all matching pixels even if disconnected.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[255,0,0,255,0,0,0,255,255,0,0,255]),"prepare red pixels separated by black");
float coverage[3];
check(image.selectColor(255,0,0,255,0,coverage) &&
      image.paintSelection(coverage,0,0,255,1.0,0),"paint the selection blue");
check(image.pixelAt(0,0,2)==255 && image.pixelAt(2,0,2)==255,"verify the reach of the fill");
<<< "blue in left and right regions",image.pixelAt(0,0,2),image.pixelAt(2,0,2) >>>;
