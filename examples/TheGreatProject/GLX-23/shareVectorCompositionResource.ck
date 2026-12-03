// GLX-23.11: reuse an editable group through one shared composition.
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
check(image.addRect(0,0,8,8,0xff0000,1.0) &&
      image.addRect(16,0,8,8,0x0000ff,1.0),"add two reference shapes");

check(image.groupShapes(0,2)==0,"group the red and blue shapes");
image.createComposition([0])=>int resource;
check(resource==0 && image.addCompositionInstance(resource,rootPath,1) &&
      image.addCompositionInstance(resource,rootPath,2),"instantiate a single resource twice");
check(image.instanceComposition([1])==resource && image.instanceComposition([2])==resource,"check the shared references");
<<< "stored compositions and total nodes",image.compositionCount(),image.shapes() >>>;
