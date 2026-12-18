// GLX-18.02: snapshot two layers into one reusable composition.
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
check(image.createLayer(rootPath,0),"create a layer");
check(image.addRect(1,1,6,6,0xff0000,1.0),"create a red source rectangle");
check(image.transferNode([1],[0],0,0),"parent the rectangle to the layer");
check(image.createLayer(rootPath,1),"create a second layer");
check(image.addCircle(22,16,3,0xffffff,1.0) && image.transferNode([2],[1],0,0),"move the circle into the second layer");
check(image.precomposeLayers(0,2)==0 && image.addCompositionInstance(0,rootPath,2),"precompose both layers");
check(image.editNode([0],0,0) && image.editNode([0],0,0),"remove original layers after the snapshot");
int pixels[4096];
check(image.exportPixelsAt(32,32,0.0,pixels),"sample RGBA pixels");
check(pixels[(3*32+3)*4+3]==255 && pixels[(16*32+22)*4+3]==255,"render both shapes from the composition");
<<< "alpha in both precomposed objects",pixels[(3*32+3)*4+3],pixels[(16*32+22)*4+3] >>>;
