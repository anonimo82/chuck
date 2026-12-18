// BLD-41.07: render an arbitrary output through a material override.
@import "../../../tools/multimedia/model/ModelAovPass.ck";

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

FlatMaterial payload(@(0.25,0.5,0.75));
[payload $ Material] @=> Material overrides[];
ModelAovPass.build([source],overrides) @=> GGen view;
check(view!=null,"build the rendering view");
view --> scene;
TextureDesc descriptor;
64=>descriptor.width=>descriptor.height;
Texture.FORMAT_RGBA8UNORM=>descriptor.format;
0=>descriptor.mips;
Texture target(descriptor);
check(ModelAovPass.configure(GG.scenePass(),scene,camera,target),"connect scene, camera and AOV target");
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
check(Math.fabs(rgba[center]-0.25)<0.012 && Math.fabs(rgba[center+1]-0.5)<0.012 && Math.fabs(rgba[center+2]-0.75)<0.012,"verify the result");
<<< "result",rgba[center],rgba[center+1],rgba[center+2] >>>;
