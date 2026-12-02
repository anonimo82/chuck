// GIM-31.12: set Raster Resolution Units.
// Arguments: input.tiff:new.tiff.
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

float resolution[3];
// Unit 1 is pixels per inch. Unit 2 is pixels per centimeter.
check(RasterIO.writeFileResolution(me.arg(0),me.arg(1),118,59,2) &&
      RasterIO.fileResolution(me.arg(1),resolution), "round-trip resolution metadata");
<<< "horizontal, vertical, unit", resolution[0], resolution[1], resolution[2] >>>;
