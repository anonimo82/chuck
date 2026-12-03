// GIM-12.19: swap the tile axes so stripes run across rows.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
RasterImage tile;
check(tile.importPixels(2,1,[255,0,0,255,0,0,255,255]),"create a two-color tile");
float coverage[8];
check(RasterIO.fillSelection(4,2,1.0,coverage),"select the entire destination");
check(image.create(4,2) && image.paintPattern(tile,coverage,[0.0,1.0,0.0,1.0,0.0,0.0],1.0,0,0),"sample tile X from destination Y");
check(image.pixelAt(0,0,0)==255 && image.pixelAt(3,0,0)==255 &&
      image.pixelAt(0,1,2)==255 && image.pixelAt(3,1,2)==255,"render one color per row");
<<< "top-row red and bottom-row blue",image.pixelAt(3,0,0),image.pixelAt(3,1,2) >>>;
