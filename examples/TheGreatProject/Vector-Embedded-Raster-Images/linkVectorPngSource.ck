// GLX-21.02: record a PNG path for explicit refresh.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
me.dir()+"../data/vector-swatch.png"=>string source;
check(image.importLinkedPng(source,4,4,12,12) && image.linkedPngSource(0)==source,
      "keep the local path alongside the rendered PNG snapshot");
check(image.refreshLinkedPng(0),"refresh the snapshot from the recorded path");
<<< "linked PNG source",image.linkedPngSource(0) >>>;
