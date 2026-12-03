// BLD-41.02: read a world-space normal from a float target.
@import "../../../tools/multimedia/model/ModelSurfacePass.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GScene scene;
scene.backgroundColor(@(0,0,0));
GCamera camera;
camera.pos(@(0,0,3));
camera --> scene;
CubeGeometry geometry;
FlatMaterial material;
GMesh source(geometry,material);
ModelSurfacePass.build([source]) @=> GGen view;
check(view!=null,"build the rendering view");
view --> scene;
TextureDesc descriptor;
64=>descriptor.width=>descriptor.height;
Texture.FORMAT_RGBA32FLOAT=>descriptor.format;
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
target.data() @=> float rgba[];
check(rgba.size()==64*64*4,"read the full target");
4*(32*64+32)=>int center;
check(Math.fabs(rgba[center])<0.001 && Math.fabs(rgba[center+1])<0.001 && Math.fabs(rgba[center+2]-1)<0.001,"verify the result");
<<< "result",rgba[center],rgba[center+1],rgba[center+2] >>>;
