// GIM-24.01: add a weave-like intensity texture to a flat raster.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[100,120,140,255,100,120,140,255,100,120,140,255]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.artisticEffect(coverage,0,4,42,[1.0,0.0,0.0],1.0), "apply the canvas texture");
check(image.pixelAt(0,0,0)==100 && image.pixelAt(1,0,0)==150, "neighboring canvas luminance samples");
<<< "neighboring canvas luminance samples", image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
