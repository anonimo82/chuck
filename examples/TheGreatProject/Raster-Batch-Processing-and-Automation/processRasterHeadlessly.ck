// GIM-35.01: process a raster image without a window or device.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage image;
check(image.create(4,4) && image.fillRect(1,1,2,2,180,60,30,255) &&
      image.trimAlpha(0),"run an in-memory headless edit");
check(image.width()==2 && image.height()==2,"check the trimmed canvas");
<<< "headless output width and height",image.width(),image.height() >>>;
