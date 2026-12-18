// GIM-31.05: read Raster Xmp.
// Arguments: tagged.jpg.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the arguments listed in the header");

int query[0];
RasterIO.readProfile(me.arg(0),2,query) => int length;
check(length>0, "find profile");
int bytes[length];
check(RasterIO.readProfile(me.arg(0),2,bytes)==length, "read profile");
<<< "profile bytes and first byte", length, bytes[0] >>>;
