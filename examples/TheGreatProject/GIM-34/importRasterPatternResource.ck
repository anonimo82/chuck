// GIM-34.09: load a local PNG for use as a pattern.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage tile,image;
check(tile.load(me.dir()+"../data/vector-swatch.png") &&
      image.create(4,4),"load a PNG pattern and create a canvas");
float coverage[16];
check(RasterIO.fillSelection(4,4,1.0,coverage) &&
      image.paintPattern(tile,coverage,[1.0,0.0,0.0,0.0,1.0,0.0],1.0,0,0),"use the imported tile in a raster fill");
check(tile.width()==2 && image.pixelAt(3,3,0)==255,"observe the imported color in a repeated tile");
<<< "imported and painted widths",tile.width(),image.width() >>>;
