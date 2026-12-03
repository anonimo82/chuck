// GIM-03.14: composite two colors using hue.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[120,100,80,255]),"prepare the backdrop color");
check(image.compositeMode(0,0,1,1,[25,50,200,255],1.0,11),"apply hue blending");
check(image.pixelAt(0,0,2)>image.pixelAt(0,0,0) && image.pixelAt(0,0,2)-image.pixelAt(0,0,0)==40,
      "shift the hue toward blue while keeping the backdrop saturation");
<<< "blended RGB",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2) >>>;
