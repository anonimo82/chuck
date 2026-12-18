// GIM-10.06: drag pigment from a red pixel into a blue pixel.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[255,0,0,255,0,0,255,255,0,255,0,255]),"prepare three different colors");
check(image.smudgeStroke([0.0,0.0,1.0,0.0,2.0,0.0],0.5,1.0,1.0),"drag a sampled pigment reservoir");
check(image.pixelAt(1,0,0)==255 && image.pixelAt(2,0,2)==255,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(1,0,0),image.pixelAt(2,0,2) >>>;
