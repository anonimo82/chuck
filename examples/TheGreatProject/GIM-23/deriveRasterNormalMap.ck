// GIM-23.05: encode normals from a height ramp in the red channel.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,255,100,100,100,255,200,200,200,255]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.morphologyRaster(coverage,3,1,0,0.5,1.0), "derive normals from central differences");
check(image.pixelAt(1,0,0)<128 && image.pixelAt(1,0,1)==128 && image.pixelAt(1,0,2)>128, "RGB normal for an upward horizontal slope");
<<< "RGB normal for an upward horizontal slope", image.pixelAt(1,0,0),image.pixelAt(1,0,1),image.pixelAt(1,0,2) >>>;
