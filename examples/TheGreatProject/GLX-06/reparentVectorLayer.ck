// GLX-06.10: place one layer under another.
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
check(image.createLayer(rootPath,1) && image.setNodeName([1],"Details"),"create a sibling layer");
check(image.transferNode([1],[0],0,0) && image.layerState([0,0])==2,"assign the first layer as its parent");
<<< "nested layer name",image.nodeName([0,0]) >>>;
