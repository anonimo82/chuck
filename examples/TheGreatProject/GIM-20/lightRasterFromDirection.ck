// GIM-20.04: light an image with a directional source over a luminance-derived surface.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[200,100,50,255,200,100,50,255,200,100,50,255]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.lightAndShadow(coverage,3,1,[1.0,0.0,1.0,1.0,1.0,1.0],1.0), "apply directional shading");
check(image.pixelAt(1,0,0)==141 && image.pixelAt(1,0,3)==255, "angled light on the flat surface");
<<< "angled light on the flat surface", image.pixelAt(1,0,0),image.pixelAt(1,0,3) >>>;
