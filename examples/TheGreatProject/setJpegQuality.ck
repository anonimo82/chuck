// GIM-30.10: set Jpeg Quality.
// Arguments: new.jpg.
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
95 => int quality;
check(image.saveJPEG(me.arg(0),quality,0x000000), "save JPEG");
<<< "JPEG quality", quality >>>;
