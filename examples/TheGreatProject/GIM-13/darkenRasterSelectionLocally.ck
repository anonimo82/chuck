// GIM-13.07: darken only the selected pixel.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[120,120,120,255,120,120,120,255,120,120,120,255]),"prepare the local correction fixture");
check(image.retouchSelection([0.0,1.0,0.0],1,0,0.50,0.00),"apply the local correction");
check(image.pixelAt(0,0,0)==120 && image.pixelAt(1,0,0)==60,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
