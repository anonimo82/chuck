// GIM-15.01: add an offset to encoded brightness.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[64,64,64,200]),"prepare a sample color");
check(image.adjustTone([1.0],0,[0.25]),"apply the selected tone adjustment");
check(image.pixelAt(0,0,0)==128 && image.pixelAt(0,0,3)==200,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2),image.pixelAt(0,0,3) >>>;
