// GIM-15.13: convert a color to weighted gray.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[255,0,0,200]),"prepare a sample color");
float emptyParams[0];
check(image.adjustTone([1.0],5,emptyParams),"apply the selected tone adjustment");
check(image.pixelAt(0,0,0)>0 && image.pixelAt(0,0,0)==image.pixelAt(0,0,1) && image.pixelAt(0,0,1)==image.pixelAt(0,0,2) && image.pixelAt(0,0,3)==200,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2),image.pixelAt(0,0,3) >>>;
