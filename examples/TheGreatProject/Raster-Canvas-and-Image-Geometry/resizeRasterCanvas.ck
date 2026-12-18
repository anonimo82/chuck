// GIM-01.05: expand a canvas while moving its pixels.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[200,50,25,255]),"create one opaque pixel");
check(image.resizeCanvas(4,3,2,1) && image.pixelAt(2,1,0)==200 && image.pixelAt(0,0,3)==0,
      "offset the original pixel and leave transparent padding");
<<< "raster width and height",image.width(),image.height() >>>;
