// GIM-15.19: redistribute three luma levels with histogram equalization.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[64,64,64,255,128,128,128,255,192,192,192,255]),"prepare known tonal values");
float emptyParams[0];
check(image.adjustAutoTone([1.0,1.0,1.0],2,1.0,emptyParams),"apply the automatic tone operation");
check(image.pixelAt(0,0,0)==0 && image.pixelAt(1,0,0)==128 && image.pixelAt(2,0,0)==255,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(2,0,0) >>>;
