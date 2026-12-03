// GIM-35.03: run raster edits in a prescribed order.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage image;
check(image.create(4,4) && image.fillRect(1,1,2,2,100,50,20,255),"draw into a transparent buffer");
check(image.trimAlpha(0) && image.resize(4,4) && image.invertChannel(0),"trim, resample, then invert red");
check(image.width()==4 && image.pixelAt(3,3,0)==155,"observe the final pipeline result");
<<< "processed width and red byte",image.width(),image.pixelAt(3,3,0) >>>;
