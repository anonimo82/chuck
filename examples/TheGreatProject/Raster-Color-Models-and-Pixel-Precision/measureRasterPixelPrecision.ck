// GIM-14.08: inspect RGBA8 quantization and byte range.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;

0.5=>float normalizedRed;
Math.round(normalizedRed*255) $ int=>int redByte;
check(image.importPixels(1,1,[redByte,0,0,255]),"store normalized color as an eight-bit sample");
check(!image.setPixel(0,0,256,0,0,255),"reject a value beyond the byte range");
check(image.pixelAt(0,0,0)==128,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(0,0,0)/255.0 >>>;
