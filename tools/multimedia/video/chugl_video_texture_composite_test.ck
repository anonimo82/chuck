@import "./VideoTextureComposite.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

RasterImage red, blue, matte;
red.create(4,4);
red.fill(255,0,0,255);
blue.create(4,4);
blue.fill(0,0,255,255);
matte.create(4,4);
matte.fill(128,128,128,255);
PBRMaterial left, middle, right;
verify(VideoTextureComposite.pair(left,red,right,blue) &&
       VideoTextureComposite.masked(middle,red,blue,matte) &&
       left.colorMap()!=right.colorMap() && middle.colorMap().width()==4,
       "independent video maps and composited mask texture bind to ChuGL");
GScene scene;
scene.ambient(@(1,1,1));
scene.light().intensity(0);
scene.backgroundColor(@(0,0,0));
GCamera camera;
camera.pos(@(0,0,3));
camera.orthographic();
camera.viewSize(2);
camera --> scene;
PlaneGeometry plane;
GMesh a(plane,left), b(plane,middle), c(plane,right);
a.posX(-1.25);
c.posX(1.25);
a --> scene; b --> scene; c --> scene;
TextureDesc desc;
128=>desc.width;
64=>desc.height;
Texture.FORMAT_RGBA8UNORM=>desc.format;
0=>desc.mips;
Texture output(desc);
GG.scenePass().scene(scene,camera);
GG.scenePass().msaa(0);
GG.scenePass().colorOutput(output);

int received;
fun void readTexture() { output.read()=>now; 1=>received; }
repeat(3) GG.nextFrame()=>now;
spork ~ readTexture();
for(0=>int i;i<120 && !received;i++) GG.nextFrame()=>now;
verify(received && output.data().size()==128*64*4, "offscreen three-mesh texture readback");
output.data() @=> float rgb[];
(32*128+24)*4=>int first;
(32*128+64)*4=>int blend;
(32*128+104)*4=>int last;
verify(rgb[first]>0.1 && rgb[first+2]<0.04 && rgb[last]<0.04 && rgb[last+2]>0.1 &&
       rgb[blend]>0.1 && rgb[blend+2]>0.1, "two simultaneous source frames and grayscale mix on separate meshes");
