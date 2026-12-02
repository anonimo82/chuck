// GIM-31.08: preserve Raster Profiles.
// Arguments: xmp-tagged.jpg:new.jpg.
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

[69,120,105,102,0,0,73,73,42,0,8,0,0,0,1,0,
 18,1,3,0,1,0,0,0,6,0,0,0,0,0,0,0] @=> int profile[];
int query[0];
RasterIO.readProfile(me.arg(0),2,query) => int before;
check(before>0 && RasterIO.writeProfile(me.arg(0),me.arg(1),0,profile), "add EXIF");
<<< "XMP bytes before and after", before, RasterIO.readProfile(me.arg(1),2,query) >>>;
