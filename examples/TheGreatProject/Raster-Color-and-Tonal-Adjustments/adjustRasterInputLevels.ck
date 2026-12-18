// GIM-15.05: map the input black and white points to the full range.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[64,128,192,200]),"prepare a sample color");
check(image.adjustTone([1.0],4,[0.25,0.75,1.0,0.0,1.0]),"apply the selected tone adjustment");
check(image.pixelAt(0,0,0)<=1 && image.pixelAt(0,0,2)==255 && image.pixelAt(0,0,3)==200,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2),image.pixelAt(0,0,3) >>>;
