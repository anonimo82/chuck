// GIM-20.13: darken the perimeter with an adjustable radial vignette.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[200,200,200,255,200,200,200,255,200,200,200,255]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.luminousEffect(coverage,5,0,[1.0,0.0,1.0,0.0,0.0,0.0,0.0],1.0), "apply the luminous effect");
check(image.pixelAt(0,0,0)==0 && image.pixelAt(1,0,0)==200, "rendered light samples");
<<< "rendered light samples", image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
