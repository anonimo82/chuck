// GIM-20.07: emboss an intensity ramp with directional height differences.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[50,50,50,255,100,100,100,255,150,150,150,255]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.lightAndShadow(coverage,6,0,[1.0,0.0,1.0,1.0,1.0,1.0],1.0), "emboss the height ramp");
check(image.pixelAt(1,0,0)>128 && image.pixelAt(1,0,0)==image.pixelAt(1,0,1), "raised grayscale response");
<<< "raised grayscale response", image.pixelAt(1,0,0),image.pixelAt(1,0,1) >>>;
