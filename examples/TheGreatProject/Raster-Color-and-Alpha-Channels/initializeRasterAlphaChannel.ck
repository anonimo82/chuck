// GIM-04.08: initialize raw alpha to fully opaque.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[10,20,30,128,40,50,60,255]),"load two RGBA pixels");
check(image.fillChannel(3,255) && image.pixelAt(0,0,3)==255 &&
      image.pixelAt(0,0,0)==10,"initialize alpha without changing RGB");
<<< "initialized alpha",image.pixelAt(0,0,3) >>>;
