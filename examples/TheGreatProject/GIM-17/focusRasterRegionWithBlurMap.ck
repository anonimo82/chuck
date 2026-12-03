// GIM-17.08: keep one subject sharp while softening the rest.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(5,1,[0,0,0,255,255,255,255,255,0,0,0,255,255,255,255,255,0,0,0,255]),"prepare a sharp subject and a bright background detail");
check(image.blurRadiusMap([1.0,1.0,1.0,1.0,1.0],[1.0,0.0,1.0,1.0,1.0],0,1,1.0),"filter the input pixels");
check(image.pixelAt(1,0,0)==255 && image.pixelAt(3,0,0)<255,"verify the result");
<<< "result",image.pixelAt(1,0,0) >>>;
