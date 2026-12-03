// GIM-01.07: extract an in-bounds rectangular region.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[255,0,0,255,0,255,0,255,0,0,255,255]),"load three colored pixels");
check(image.crop(1,0,2,1) && image.width()==2 && image.pixelAt(0,0,1)==255 &&
      image.pixelAt(1,0,2)==255,"keep the green and blue pixels");
<<< "cropped width",image.width() >>>;
