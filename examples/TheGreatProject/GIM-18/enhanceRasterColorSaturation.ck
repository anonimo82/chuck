// GIM-18.08: increase color separation with a saturation adjustment.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[150,100,75,255]), "import the source pixels");
float coverage[1];
check(RasterIO.fillSelection(1,1,1.0,coverage), "select the canvas");
check(image.adjustChroma(coverage,0,[0.0,1.5]), "increase HSV saturation");
check(image.pixelAt(0,0,0)==150 && image.pixelAt(0,0,2)<75, "enhanced red and blue bytes");
<<< "enhanced red and blue bytes", image.pixelAt(0,0,0),image.pixelAt(0,0,2) >>>;
