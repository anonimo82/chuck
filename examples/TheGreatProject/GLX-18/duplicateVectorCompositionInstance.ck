// GLX-18.05: duplicate an instance while preserving the shared resource.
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
check(image.addRect(1,1,6,6,0xff0000,1.0),"create a red source rectangle");
image.createComposition([0])=>int resource;
check(resource==0,"snapshot the source shape");
check(image.addCompositionInstance(resource,rootPath,1),"add a shared instance");
check(image.editNode([1],1,0) && image.instanceComposition([2])==resource,"duplicate the instance");
<<< "original and duplicate node types",image.nodeType([1]),image.nodeType([2]) >>>;
