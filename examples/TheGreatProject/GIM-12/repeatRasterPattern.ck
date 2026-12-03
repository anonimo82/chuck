// GIM-12.05: repeat a small tile across a larger canvas.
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
float coverage[6];
check(RasterIO.fillSelection(6,1,1.0,coverage),"select the entire destination");
check(image.create(6,1) && image.paintPattern(tile,coverage,[1.0,0.0,0.0,0.0,1.0,0.0],1.0,0,0),"tile the source three times");
for(0=>int i;i<6;i++) check(image.pixelAt(i,0,i%2*2)==255,"verify each repeating color");
<<< "tile width and filled canvas width",tile.width(),image.width() >>>;
