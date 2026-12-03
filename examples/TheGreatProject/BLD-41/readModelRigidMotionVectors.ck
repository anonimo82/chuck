// BLD-41.03: read the signed displacement of a translated mesh.
@import "../../../tools/multimedia/model/ModelMotionPass.ck";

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
PlaneGeometry geometry;
FlatMaterial material;
GMesh source(geometry,material);

camera.orthographic();
camera.viewSize(2);
camera.aspect(1);
source.posX(0.25);

ModelMotionPass.build(source,[1.0,0.0,0.0,0.0,0.0,1.0,0.0,0.0,
                             0.0,0.0,1.0,0.0,0.0,0.0,0.0,1.0]) @=> GGen view;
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
check(Math.fabs(rgba[center]-0.125)<0.001 && Math.fabs(rgba[center+1])<0.001,"verify the result");
<<< "result",rgba[center],rgba[center+1] >>>;
