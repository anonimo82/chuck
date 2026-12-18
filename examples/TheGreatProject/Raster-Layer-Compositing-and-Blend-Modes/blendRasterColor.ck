// GIM-03.17: composite two colors using color.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[100,100,100,255]),"prepare the backdrop color");
check(image.compositeMode(0,0,1,1,[200,50,25,255],1.0,14),"apply color blending");
check(Math.fabs(image.pixelAt(0,0,0)-208)<=1,"check the resulting color");
<<< "blended RGB",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2) >>>;
