// GIM-15.16: reduce encoded color to two levels.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[90,128,200,200]),"prepare a sample color");
check(image.adjustTone([1.0],7,[2.0]),"apply the selected tone adjustment");
check(image.pixelAt(0,0,0)==0 && image.pixelAt(0,0,2)==255 && image.pixelAt(0,0,3)==200,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2),image.pixelAt(0,0,3) >>>;
