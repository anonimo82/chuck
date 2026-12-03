// GIM-20.14: shade opposite sides of an alpha silhouette to suggest a bevel.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(5,1,[0,0,0,0,128,128,128,255,128,128,128,255,128,128,128,255,0,0,0,0]), "import the source pixels");
float coverage[5];
check(RasterIO.fillSelection(5,1,1.0,coverage), "select the canvas");
check(image.luminousEffect(coverage,6,1,[2.0,0.0,1.0,1.0,1.0,1.0,0.0],1.0), "apply the luminous effect");
check(image.pixelAt(1,0,0)>128 && image.pixelAt(3,0,0)<128, "rendered light samples");
<<< "rendered light samples", image.pixelAt(1,0,0),image.pixelAt(3,0,0) >>>;
