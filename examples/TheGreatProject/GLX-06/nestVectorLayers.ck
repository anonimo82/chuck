// GLX-06.03: create a child layer.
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
check(image.createLayer([0],0) && image.layerState([0,0])==2,"create a visible nested layer");
<<< "children in the parent layer",image.nodeChildren([0]) >>>;
