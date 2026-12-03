// GIM-35.05: apply a single edit with caller-selected values.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


fun int tint(RasterImage image, int red, int green, int blue) {
    return image.fill(red,green,blue,255);
}

RasterImage firstImage,otherImage;
check(firstImage.create(2,1) && otherImage.create(2,1),"create two input images");
check(tint(firstImage,200,30,20) && tint(otherImage,30,80,200),"reuse the same edit with different colors");
check(firstImage.pixelAt(0,0,0)==200 && otherImage.pixelAt(0,0,2)==200,"observe both parameter sets");
<<< "first red and second blue",firstImage.pixelAt(0,0,0),otherImage.pixelAt(0,0,2) >>>;
