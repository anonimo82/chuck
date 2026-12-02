// GIM-30.02: export Raster Image.
// Arguments: new.png.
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

check(me.args()==1, "Supply the arguments listed in the header");
requireNewFile(me.arg(0));

RasterImage image;
check(image.create(16,16) && image.fill(230,40,70,128), "create RGBA image");
check(image.save(me.arg(0)), "export image");
<<< "saved", me.arg(0) >>>;
