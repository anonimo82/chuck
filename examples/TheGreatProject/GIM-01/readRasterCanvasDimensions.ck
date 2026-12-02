// GIM-01.04: query the dimensions in pixels.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(9,4) && image.width()==9 && image.height()==4,"allocate and query a nine-by-four canvas");
<<< "raster width and height",image.width(),image.height() >>>;
