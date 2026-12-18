// GIM-20.06: multiply the image by uniform tinted ambient light.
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
check(image.lightAndShadow(coverage,5,0,[0.0,0.0,1.0,0.5,1.0,0.5],1.0), "apply half-strength ambient illumination");
check(image.pixelAt(1,0,0)==100 && image.pixelAt(1,0,1)==25, "ambient red and green");
<<< "ambient red and green", image.pixelAt(1,0,0),image.pixelAt(1,0,1) >>>;
