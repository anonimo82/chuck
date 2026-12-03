// GLX-06.01: create an editable layer.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
int rootPath[0];
check(image.createLayer(rootPath,0),"create a top-level layer");
check(image.layerState([0])==2,"create a visible layer");
<<< "layer state and child count",image.layerState([0]),image.nodeChildren([0]) >>>;
