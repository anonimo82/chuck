// BLD-42.03: bake a source texture multiplied by tint into a UV atlas.
@import "../../../tools/multimedia/model/ModelUVBake.ck";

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

scene.ambient(@(0.5,0.5,0.5));
scene.light().intensity(0);
ModelUVBake.view(source,2,Texture.whitePixel(),@(0.25,0.5,0.75)) @=> GGen view;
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
target.data() @=> float rgba[];
check(rgba.size()==64*64*4,"read the full target");
4*(32*64+32)=>int center;
check(Math.fabs(rgba[center]-0.25)<0.012 && Math.fabs(rgba[center+2]-0.75)<0.012 && rgba[center+3]>0.99,"verify the result");
<<< "result",rgba[center],rgba[center+1],rgba[center+2] >>>;
