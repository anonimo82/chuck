// GIM-31.07: remove Raster Profile.
// Arguments: tagged.jpg:new.jpg.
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

int empty[0];
check(RasterIO.readProfile(me.arg(0),2,empty)>0, "find source XMP");
check(RasterIO.writeProfile(me.arg(0),me.arg(1),2,empty), "remove XMP");
<<< "remaining XMP bytes", RasterIO.readProfile(me.arg(1),2,empty) >>>;
