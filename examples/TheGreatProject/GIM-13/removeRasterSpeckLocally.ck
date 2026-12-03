// GIM-13.10: remove an isolated bright blemish with a thresholded median.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[40,40,40,255,230,230,230,255,40,40,40,255]),"prepare the local correction fixture");
check(image.retouchSelection([0.0,1.0,0.0],5,1,1.00,0.20),"apply the local correction");
check(image.pixelAt(0,0,0)==40 && image.pixelAt(1,0,0)==40,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
