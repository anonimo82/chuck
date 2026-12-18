// GLX-06.04: change stacking order of layers.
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
check(image.setNodeName([0],"Clouds") && image.createLayer(rootPath,1) &&
      image.setNodeName([1],"Hills"),"name two layers");
check(image.editNode([0],2,1) && image.nodeName([1])=="Clouds","move Clouds above Hills");
<<< "layer order",image.nodeName([0]),image.nodeName([1]) >>>;
