// GIM-03.01: composite a half-transparent source over an opaque backdrop.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;

check(image.importPixels(1,1,[255,0,0,255]),"prepare opaque red");
check(image.composite(0,0,1,1,[0,0,255,128],1.0),"composite translucent blue over red");
check(image.pixelAt(0,0,0)==127 && image.pixelAt(0,0,2)==128 && image.pixelAt(0,0,3)==255,
      "verify the source-over blend");
<<< "red, blue and output alpha",image.pixelAt(0,0,0),image.pixelAt(0,0,2),image.pixelAt(0,0,3) >>>;
