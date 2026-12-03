// GIM-15.12: colorize gray using a single green hue.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[128,128,128,255]),"prepare the source color");
check(image.adjustChroma([1.0],3,[120.0,1.0,0.5]),"apply the chromatic adjustment");
check(image.pixelAt(0,0,1)>image.pixelAt(0,0,0) && image.pixelAt(0,0,1)>image.pixelAt(0,0,2),"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2) >>>;
