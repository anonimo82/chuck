// GIM-15.07: increase red and reduce blue independently.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[100,100,100,200]),"prepare a sample color");
check(image.adjustTone([1.0],9,[0.2,0.0,-0.2]),"apply the selected tone adjustment");
check(image.pixelAt(0,0,0)==151 && image.pixelAt(0,0,1)==100 && image.pixelAt(0,0,2)==49 && image.pixelAt(0,0,3)==200,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2),image.pixelAt(0,0,3) >>>;
