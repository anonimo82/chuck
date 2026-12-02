// GIM-03.15: composite two colors using saturation.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[120,100,80,255]),"prepare the backdrop color");
check(image.compositeMode(0,0,1,1,[200,50,25,255],1.0,12),"apply saturation blending");
check(image.pixelAt(0,0,0)-image.pixelAt(0,0,2)>40,"check the resulting color");
<<< "blended RGB",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2) >>>;
