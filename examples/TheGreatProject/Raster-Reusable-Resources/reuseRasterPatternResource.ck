// GIM-34.03: reuse a pattern image at two sampling offsets.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage tile,left,right;
float coverage[4];
check(tile.importPixels(2,1,[255,0,0,255,0,0,255,255]) &&
      left.create(4,1) && right.create(4,1) &&
      RasterIO.fillSelection(4,1,1.0,coverage),"prepare a reusable tile image");
check(left.paintPattern(tile,coverage,[1.0,0.0,0.0,0.0,1.0,0.0],1.0,0,0) &&
      right.paintPattern(tile,coverage,[1.0,0.0,1.0,0.0,1.0,0.0],1.0,0,0),"paint the tile with two phases");
check(left.pixelAt(0,0,0)==255 && right.pixelAt(0,0,2)==255,"check the two starting colors");
<<< "tile width and both starting colors",tile.width(),left.pixelAt(0,0,0),right.pixelAt(0,0,2) >>>;
