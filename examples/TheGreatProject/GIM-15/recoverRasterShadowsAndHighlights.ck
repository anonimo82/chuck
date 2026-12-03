// GIM-15.24: lift shadow samples and reduce highlight samples.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[64,64,64,255,192,192,192,255]),"prepare known tonal values");
check(image.adjustAutoTone([1.0,1.0],4,1.0,[0.5,0.5]),"apply the automatic tone operation");
check(image.pixelAt(0,0,0)>64 && image.pixelAt(1,0,0)<192,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
