// GIM-15.08: warm neutral gray with opposing red and blue gains.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[128,128,128,255]),"prepare known tonal values");
check(image.adjustAutoTone([1.0],0,1.0,[1.0]),"apply the automatic tone operation");
check(image.pixelAt(0,0,0)>128 && image.pixelAt(0,0,2)<128,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(0,0,2) >>>;
