// GIM-15.23: rotate colors in HSL while retaining relative lightness.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[128,0,0,255]),"prepare the source color");
check(image.adjustChroma([1.0],1,[240.0,1.0]),"apply the chromatic adjustment");
check(image.pixelAt(0,0,2)==128 && image.pixelAt(0,0,0)==0,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2) >>>;
