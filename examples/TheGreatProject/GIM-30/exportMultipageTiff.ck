// GIM-30.06: export Multipage Tiff.
// Arguments: new.tiff.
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

RasterImage red, blue;
RasterSequence sequence;
check(red.create(8,8) && red.fill(255,0,0,255) &&
      blue.create(8,8) && blue.fill(0,0,255,255), "create source images");
check(sequence.append(red,0) && sequence.append(blue,0) && sequence.save(me.arg(0),0), "save TIFF");
<<< "pages written", sequence.count() >>>;
