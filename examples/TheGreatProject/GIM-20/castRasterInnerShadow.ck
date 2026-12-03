// GIM-20.02: darken the subject at an inward shadow edge.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,0,200,100,50,255,0,0,0,0]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.lightAndShadow(coverage,1,0,[1.0,0.0,0.0,0.0,0.0,1.0],1.0), "render the shadow");
check(image.pixelAt(1,0,0)==0 && image.pixelAt(2,0,3)==0, "shadow and subject samples");
<<< "shadow and subject samples", image.pixelAt(1,0,0),image.pixelAt(2,0,3) >>>;
