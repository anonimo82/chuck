// GIM-31.04: write Raster Iptc.
// Arguments: input.jpg:new.jpg.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

fun void requireNewFile(string path) {
    FileIO existing;
    if(existing.open(path,FileIO.READ)) {
        existing.close();
        check(0, "Choose a new output file: " + path);
    }
}

check(me.args()==2, "Supply the arguments listed in the header");
requireNewFile(me.arg(1));

[28,2,5,0,5,83,116,117,100,121] @=> int profile[];
int query[0];
check(RasterIO.writeProfile(me.arg(0),me.arg(1),1,profile), "write profile");
<<< "stored profile bytes", RasterIO.readProfile(me.arg(1),1,query) >>>;
