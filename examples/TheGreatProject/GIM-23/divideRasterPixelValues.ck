// GIM-23.10: divide by a raster sample with a preserve-on-zero policy.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[64,64,64,128,70,70,70,255]), "import the source pixels");
float coverage[2];
check(RasterIO.fillSelection(2,1,1.0,coverage), "select the canvas");
RasterImage operand;
check(operand.importPixels(2,1,[128,128,128,255,0,0,0,255]), "set the source operand");
check(image.pixelArithmetic(operand,coverage,4,2,7,1.0), "apply pixel arithmetic to RGB");
check(image.pixelAt(0,0,0)==128 && image.pixelAt(0,0,3)==128 && image.pixelAt(1,0,0)==70, "computed intensity and unchanged alpha");
<<< "computed intensity and unchanged alpha", image.pixelAt(0,0,0),image.pixelAt(0,0,3),image.pixelAt(1,0,0) >>>;
