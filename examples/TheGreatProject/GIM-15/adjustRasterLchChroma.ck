// GIM-15.11: reduce CIELCH chroma to zero.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[255,0,0,255]),"prepare the source color");
check(image.adjustChroma([1.0],2,[0.0,0.0]),"apply the chromatic adjustment");
check(Math.abs(image.pixelAt(0,0,0)-image.pixelAt(0,0,1))<=1 && Math.abs(image.pixelAt(0,0,1)-image.pixelAt(0,0,2))<=1,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2) >>>;
