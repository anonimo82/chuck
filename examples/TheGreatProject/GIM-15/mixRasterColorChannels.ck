// GIM-15.21: swap red and blue with a channel matrix.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[30,60,90,200]),"prepare a sample color");
check(image.adjustTone([1.0],10,[0.0,0.0,1.0,0.0,1.0,0.0,1.0,0.0,0.0]),"apply the selected tone adjustment");
check(image.pixelAt(0,0,0)==90 && image.pixelAt(0,0,1)==60 && image.pixelAt(0,0,2)==30 && image.pixelAt(0,0,3)==200,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2),image.pixelAt(0,0,3) >>>;
