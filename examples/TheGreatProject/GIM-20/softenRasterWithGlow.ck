// GIM-20.10: add soft glow based on blurred luminance.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[128,128,128,255,128,128,128,255,128,128,128,255]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.luminousEffect(coverage,2,0,[1.0,0.0,1.0,1.0,1.0,1.0,0.0],1.0), "apply the luminous effect");
check(image.pixelAt(1,0,0)>128, "rendered light samples");
<<< "rendered light samples", image.pixelAt(1,0,0) >>>;
