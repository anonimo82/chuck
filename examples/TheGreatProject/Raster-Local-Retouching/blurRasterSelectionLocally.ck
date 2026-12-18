// GIM-13.08: soften a bright local spot with a box filter.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]),"prepare the local correction fixture");
check(image.retouchSelection([0.0,1.0,0.0],3,1,1.00,0.00),"apply the local correction");
check(image.pixelAt(0,0,0)==0 && image.pixelAt(1,0,0)==85,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
