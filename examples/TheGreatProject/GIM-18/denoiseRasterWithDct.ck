// GIM-18.04: attenuate high-frequency coefficients with block DCT denoising.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.filterTransform(coverage,0,1,1.0,1.0), "attenuate DCT AC coefficients");
check(image.pixelAt(1,0,0)<255 && image.pixelAt(1,0,3)==255, "filtered impulse intensity and alpha");
<<< "filtered impulse intensity and alpha", image.pixelAt(1,0,0),image.pixelAt(1,0,3) >>>;
