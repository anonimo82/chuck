// GIM-31.10: apply Raster Orientation.
// Arguments: oriented.tiff:new.tiff.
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

RasterIO.fileOrientation(me.arg(0)) => int orientation;
check(orientation>0 && RasterIO.autoOrientFile(me.arg(0),me.arg(1)), "apply orientation");
<<< "orientation before and after", orientation, RasterIO.fileOrientation(me.arg(1)) >>>;
