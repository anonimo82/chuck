// GIM-20.12: add glow inside an opaque silhouette while preserving coverage.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,0,0,0,0,255,0,0,0,0]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.luminousEffect(coverage,4,1,[1.0,0.0,1.0,1.0,1.0,1.0,0.0],1.0), "apply the luminous effect");
check(image.pixelAt(1,0,0)>0 && image.pixelAt(0,0,3)==0, "rendered light samples");
<<< "rendered light samples", image.pixelAt(1,0,0),image.pixelAt(0,0,3) >>>;
