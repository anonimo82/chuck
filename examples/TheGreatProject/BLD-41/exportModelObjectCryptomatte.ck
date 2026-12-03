// BLD-41.06: render an object matte and save ranked coverage as OpenEXR.
// Arguments: unused output path ending in .exr.
@import "../../../tools/multimedia/model/ModelCryptomatte.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply an unused .exr output path");
check(ModelIO.cryptomatteAvailable(),"use a ModelIO build with OpenEXR support");
GScene scene;
scene.backgroundColor(@(0,0,0));
GCamera camera;
camera.pos(@(0,0,3));
camera --> scene;
CubeGeometry geometry;
FlatMaterial material;
GMesh source(geometry,material);
int hashes[0];
ModelCryptomatte.build([source],["SampleCube"],hashes) @=> GGen view;
check(hashes.size()==1,"hash the stable object name");
check(view!=null,"build the rendering view");
view --> scene;
TextureDesc descriptor;
64=>descriptor.width=>descriptor.height;
Texture.FORMAT_RGBA8UNORM=>descriptor.format;
0=>descriptor.mips;
Texture target(descriptor);
GG.scenePass().scene(scene,camera);
GG.scenePass().msaa(0);
GG.scenePass().colorOutput(target);
repeat(3) GG.nextFrame()=>now;

int complete;
fun void readTarget() {
    target.read()=>now;
    1=>complete;
}
spork ~ readTarget();
for(0=>int i;i<120 && !complete;i++) GG.nextFrame()=>now;
check(complete,"read the render target before the frame deadline");
check(ModelCryptomatte.save(target,me.arg(0),"cryptoObject",2,hashes),"write the ranked object coverage");
<<< "saved Cryptomatte object hash",hashes[0] >>>;
