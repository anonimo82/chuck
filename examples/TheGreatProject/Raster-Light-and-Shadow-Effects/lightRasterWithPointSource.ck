// GIM-20.05: position a point light above the center of the image.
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
check(image.lightAndShadow(coverage,4,1,[1.0,0.0,1.0,1.0,1.0,1.0],1.0), "apply local point illumination");
check(image.pixelAt(0,0,0)<image.pixelAt(1,0,0) && image.pixelAt(1,0,0)==200, "off-axis and central intensity");
<<< "off-axis and central intensity", image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
