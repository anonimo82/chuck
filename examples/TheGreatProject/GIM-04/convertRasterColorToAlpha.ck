// GIM-04.10: remove a white background by converting it to transparency.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[255,255,255,255,255,128,128,255]),"prepare white and pale red pixels");
check(image.colorToAlpha(255,255,255) && image.pixelAt(0,0,3)==0 &&
      image.pixelAt(1,0,1)==0 && image.pixelAt(1,0,3)==127,"recover red with partial coverage");
<<< "background and red alpha",image.pixelAt(0,0,3),image.pixelAt(1,0,3) >>>;
