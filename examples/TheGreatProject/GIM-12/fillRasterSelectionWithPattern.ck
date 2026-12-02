// GIM-12.04: apply a tiled pattern only inside selection coverage.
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
check(image.create(4,1),"create a raster canvas");
[0.0,1.0,1.0,0.0] @=> float coverage[];
check(image.paintPattern(tile,coverage,[1.0,0.0,0.0,0.0,1.0,0.0],1.0,0,0),"fill only the middle pixels");
check(image.pixelAt(0,0,3)==0 && image.pixelAt(1,0,2)==255 && image.pixelAt(2,0,0)==255,"observe the masked tile");
<<< "edge alpha and interior blue",image.pixelAt(0,0,3),image.pixelAt(1,0,2) >>>;
