// GIM-15.15: invert HSV brightness while retaining hue and saturation.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[64,0,0,255]),"prepare the source color");
float emptyParams[0];
check(image.adjustChroma([1.0],4,emptyParams),"apply the chromatic adjustment");
check(image.pixelAt(0,0,0)==191 && image.pixelAt(0,0,1)==0,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2) >>>;
