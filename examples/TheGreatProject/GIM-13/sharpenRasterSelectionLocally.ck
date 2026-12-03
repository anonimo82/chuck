// GIM-13.09: sharpen the selected sample against its neighbors.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[45,45,45,255,120,120,120,255,45,45,45,255]),"prepare the local correction fixture");
check(image.retouchSelection([0.0,1.0,0.0],4,1,1.00,0.00),"apply the local correction");
check(image.pixelAt(0,0,0)==45 && image.pixelAt(1,0,0)==170,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
