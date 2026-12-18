// GLX-23.10: instantiate a shared image twice.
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

image.createSharedPng(me.dir()+"../data/vector-swatch.png",8,8)=>int resource;
check(resource>=0 && image.addCompositionInstance(resource,rootPath,0) &&
      image.addCompositionInstance(resource,rootPath,1),"build two instances of one PNG");
check(image.transformNode([1],[1.0,0.0,0.0,1.0,16.0,0.0]),"position the second instance");
int pixels[4096];
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(4*32+4)*4+0]==255 && pixels[(4*32+20)*4+0]==255,"render both copies");
<<< "red channel of both PNG instances",pixels[(4*32+4)*4+0],pixels[(4*32+20)*4+0] >>>;
