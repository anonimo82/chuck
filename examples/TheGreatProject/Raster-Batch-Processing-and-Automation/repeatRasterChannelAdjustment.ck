// GIM-35.08: repeat a small tone change over an image.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage image;
check(image.importPixels(1,1,[80,80,80,255]),"prepare the source pixel");
repeat(3) {
    check(image.adjustTone([1.0],0,[0.1]),"apply the same brightness increment");
}
check(image.pixelAt(0,0,0)>150 && image.pixelAt(0,0,0)<165,"measure the cumulative adjustment");
<<< "brightness after three passes",image.pixelAt(0,0,0) >>>;
