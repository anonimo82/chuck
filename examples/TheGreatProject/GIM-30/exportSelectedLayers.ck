// GIM-30.12: export Selected Layers.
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

RasterImage red, blue;
RasterLayers layers;
check(red.create(8,8) && red.fill(255,0,0,255) &&
      blue.create(8,8) && blue.fill(0,0,255,255), "create source images");
check(layers.addLayer(red,"base",0,0)==0 && layers.addLayer(blue,"overlay",0,0)==1, "build layers");
check(layers.saveSelectionPNG([1],me.arg(0)), "save only overlay");
<<< "selected layer", layers.layerName(1) >>>;
