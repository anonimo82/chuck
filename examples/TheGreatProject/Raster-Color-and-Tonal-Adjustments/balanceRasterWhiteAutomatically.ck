// GIM-15.18: neutralize a uniform color cast with gray-world white balance.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[160,120,80,255,160,120,80,255]),"prepare known tonal values");
float emptyParams[0];
check(image.adjustAutoTone([1.0,1.0],1,1.0,emptyParams),"apply the automatic tone operation");
check(Math.abs(image.pixelAt(0,0,0)-image.pixelAt(0,0,2))<=1,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
