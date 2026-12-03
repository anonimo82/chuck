// GIM-13.11: suppress a narrow dark scratch using a neighborhood median.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[170,170,170,255,10,10,10,255,170,170,170,255]),"prepare the local correction fixture");
check(image.retouchSelection([0.0,1.0,0.0],5,1,1.00,0.20),"apply the local correction");
check(image.pixelAt(0,0,0)==170 && image.pixelAt(1,0,0)==170,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
