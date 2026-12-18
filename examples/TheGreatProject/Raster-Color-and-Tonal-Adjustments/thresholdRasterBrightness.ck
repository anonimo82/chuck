// GIM-15.17: threshold a color to black or white.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[150,150,150,200]),"prepare a sample color");
check(image.adjustTone([1.0],8,[0.5]),"apply the selected tone adjustment");
check(image.pixelAt(0,0,0)==255 && image.pixelAt(0,0,2)==255 && image.pixelAt(0,0,3)==200,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2),image.pixelAt(0,0,3) >>>;
