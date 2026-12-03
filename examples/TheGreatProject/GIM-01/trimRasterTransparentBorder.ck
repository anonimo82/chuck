// GIM-01.08: crop automatically around visible pixels.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(5,5) && image.fillRect(1,2,3,2,200,50,25,255),"draw within a transparent border");
check(image.trimAlpha(0) && image.width()==3 && image.height()==2,"trim to the foreground rectangle");
<<< "raster width and height",image.width(),image.height() >>>;
