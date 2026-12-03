// GIM-30.11: preserve Raster Transparency.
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
RasterImage decoded;
check(image.save(me.arg(0)) && decoded.load(me.arg(0)), "round-trip RGBA");
<<< "original and decoded alpha", image.pixelAt(0,0,3), decoded.pixelAt(0,0,3) >>>;
