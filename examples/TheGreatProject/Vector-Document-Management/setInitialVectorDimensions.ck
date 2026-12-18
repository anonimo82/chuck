// GLX-01.03: set the initial canvas dimensions.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.width()==64 && image.height()==48,"read the requested canvas dimensions");
<<< "canvas width and height",image.width(),image.height() >>>;
