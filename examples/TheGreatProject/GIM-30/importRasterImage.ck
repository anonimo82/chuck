// GIM-30.01: import Raster Image.
// Arguments: input.png.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the arguments listed in the header");

RasterImage image;
check(image.load(me.arg(0)), "load image");
<<< "dimensions", image.width(), image.height() >>>;
