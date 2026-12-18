// GIM-23.08: subtract raster channels with clipping at zero.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[100,100,100,128]), "import the source pixels");
float coverage[1];
check(RasterIO.fillSelection(1,1,1.0,coverage), "select the canvas");
RasterImage operand;
check(operand.importPixels(1,1,[50,50,50,255]), "set the source operand");
check(image.pixelArithmetic(operand,coverage,2,0,7,1.0), "apply pixel arithmetic to RGB");
check(image.pixelAt(0,0,0)==50 && image.pixelAt(0,0,3)==128, "computed intensity and unchanged alpha");
<<< "computed intensity and unchanged alpha", image.pixelAt(0,0,0),image.pixelAt(0,0,3) >>>;
