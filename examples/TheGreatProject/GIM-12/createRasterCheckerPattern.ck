// GIM-12.06: draw a reusable checker tile and paint it across a canvas.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
RasterImage tile;
check(tile.create(2,2) && tile.fill(255,255,255,255) &&
      tile.setPixel(0,0,0,0,0,255) && tile.setPixel(1,1,0,0,0,255),"build the checker tile");
float coverage[16];
check(RasterIO.fillSelection(4,4,1.0,coverage),"select the entire destination");
check(image.create(4,4) && image.paintPattern(tile,coverage,[1.0,0.0,0.0,0.0,1.0,0.0],1.0,0,0),"repeat the handmade pattern");
check(image.pixelAt(0,0,0)==0 && image.pixelAt(1,0,0)==255 && image.pixelAt(2,2,0)==0,"verify the checker repetition");
<<< "black and white pixel values",image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
