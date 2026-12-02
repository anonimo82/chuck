// GLX-06.09: convert a layer to an ordinary group.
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
check(image.addRect(0,0,16,16,0xc05030,1.0) &&
      image.transferNode([1],[0],0,0),"put the rectangle in the layer");
check(image.changeLayer([0],0) && image.layerState([0])==0 && image.nodeType([0])=="g","convert the layer and preserve its children");
<<< "group child type",image.nodeType([0,0]) >>>;
