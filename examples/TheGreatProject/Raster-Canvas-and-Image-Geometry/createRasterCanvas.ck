// GIM-01.01: create a transparent raster canvas.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(4,3) && image.loaded(),"allocate the canvas");
check(image.pixelAt(0,0,3)==0,"start with transparent pixels");
<<< "raster width and height",image.width(),image.height() >>>;
