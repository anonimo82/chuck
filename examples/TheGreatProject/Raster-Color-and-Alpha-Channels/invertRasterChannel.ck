// GIM-04.11: invert one channel while preserving neighboring components.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[10,20,30,128,40,50,60,255]),"load two RGBA pixels");
check(image.invertChannel(2) && image.pixelAt(0,0,2)==225 &&
      image.pixelAt(0,0,3)==128,"invert just the blue byte");
<<< "blue and unchanged alpha",image.pixelAt(0,0,2),image.pixelAt(0,0,3) >>>;
