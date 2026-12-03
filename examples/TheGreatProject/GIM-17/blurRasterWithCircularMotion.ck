// GIM-17.05: blur along an arc around a rotation center.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(5,5) && image.fill(0,0,0,255) &&
      image.setPixel(3,2,255,255,255,255),"place an impulse away from the spin center");
check(image.filterSpatial([1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0],4,2,1.0,[2.0,2.0,1.6]),"filter the input pixels");
check(image.pixelAt(3,2,0)>0 && image.pixelAt(3,2,0)<255,"verify the result");
<<< "result",image.pixelAt(3,2,0) >>>;
