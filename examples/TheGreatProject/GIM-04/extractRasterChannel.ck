// GIM-04.03: extract a channel as an independent array.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[10,20,30,128,40,50,60,255]),"load two RGBA pixels");
int values[2];
check(image.extractChannel(3,values,0) && values[0]==128 && values[1]==255,"extract the raw alpha samples");
<<< "two alpha samples",values[0],values[1] >>>;
