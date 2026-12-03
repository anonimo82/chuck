// GIM-35.07: branch on an invalid crop and retry with valid bounds.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage image;
check(image.create(2,2) && image.fill(90,60,30,255),"prepare a source buffer");
if(!image.crop(1,1,3,3)) {
    <<< "out-of-bounds crop rejected" >>>;
    check(image.crop(1,1,1,1),"retry with a valid crop");
}
check(image.width()==1 && image.pixelAt(0,0,0)==90,"verify the recovered output");
<<< "recovered width",image.width() >>>;
