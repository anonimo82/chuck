// GIM-04.05: create a standalone channel array and install it as alpha.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[10,20,30,128,40,50,60,255]),"load two RGBA pixels");
int coverage[2];
64=>coverage[0];
192=>coverage[1];
check(image.writeChannel(3,coverage) && image.pixelAt(1,0,3)==192,"use the auxiliary channel as image alpha");
<<< "alpha created from the auxiliary channel",image.pixelAt(0,0,3),image.pixelAt(1,0,3) >>>;
