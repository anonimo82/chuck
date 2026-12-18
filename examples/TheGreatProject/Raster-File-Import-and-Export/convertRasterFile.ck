// GIM-30.03: convert Raster File.
// Arguments: input.png:new.bmp.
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

check(RasterIO.convert(me.arg(0),me.arg(1)), "convert image");
<<< "output format", RasterIO.detectFileFormat(me.arg(1)) >>>;
