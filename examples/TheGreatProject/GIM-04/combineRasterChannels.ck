// GIM-04.04: interleave independent channels into an RGBA image.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[10,20,30,128,40,50,60,255]),"load two RGBA pixels");
check(image.combineChannels(2,1,[200,20],[30,40],[50,60],[128,255],1),"combine four one-dimensional channel arrays");
check(image.pixelAt(0,0,0)==200 && image.pixelAt(0,0,3)==128,"verify color and alpha in the result");
<<< "first pixel red and alpha",image.pixelAt(0,0,0),image.pixelAt(0,0,3) >>>;
