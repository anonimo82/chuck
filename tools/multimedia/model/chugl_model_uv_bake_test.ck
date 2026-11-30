@import "ModelUVBake.ck";
@import "ModelLightPass.ck";

GScene scene;
scene.backgroundColor(@(0.0,0.0,0.0));
scene.ambient(@(0.5,0.5,0.5));
scene.light().intensity(0.0);
GCamera camera;
camera.pos(@(0.0,0.0,3.0));
camera --> scene;
PlaneGeometry geometry;
FlatMaterial material;
GMesh mesh(geometry,material);
TextureDesc desc;
64 => desc.width => desc.height;
Texture.FORMAT_RGBA8UNORM => desc.format;
0 => desc.mips;
Texture output(desc);
GG.scenePass().scene(scene,camera);
GG.scenePass().msaa(0);
GG.scenePass().colorOutput(output);

int received;
fun void readTexture() {
    output.read() => now;
    1 => received;
}

for(0 => int mode; mode<8; mode++) {
    if(mode==4) {
        scene.light().lookAt(@(0.0,0.0,-1.0));
        scene.light().intensity(0.5);
    }
    GGen @ view;
    if(mode<4) ModelUVBake.view(mesh,mode,Texture.whitePixel(),@(0.25,0.5,0.75)) @=> view;
    else ModelLightPass.build(mesh,mode-4,Texture.whitePixel(),@(0.25,0.5,0.75)) @=> view;
    if(view==null) { <<< "FAIL build bake view", mode >>>; me.exit(); }
    view --> scene;
    repeat(3) GG.nextFrame() => now;
    0 => received;
    spork ~ readTexture();
    for(0=>int i; i<120 && !received; i++) GG.nextFrame() => now;
    if(!received) { <<< "FAIL bake readback timeout", mode >>>; me.exit(); }
    output.data() @=> float rgba[];
    output.width() => int width;
    output.height() => int height;
    if(width<1 || height<1 || rgba.size()!=width*height*4) {
        <<< "FAIL bake readback size", rgba.size() >>>;
        me.exit();
    }
    4*((height/2)*width+width/2) => int pixel;
    [@(0.5,0.5,0.5),@(0.5,0.5,1.0),@(0.25,0.5,0.75),@(0.125,0.25,0.375),
     @(0.125,0.25,0.375),@(0.125,0.25,0.375),@(0.25,0.5,0.75),
     @(0.125,0.25,0.375)] @=> vec3 expected[];
    @(rgba[pixel],rgba[pixel+1],rgba[pixel+2]) => vec3 actual;
    if((actual-expected[mode]).magnitude()>0.012 || rgba[pixel+3]<0.99) {
        <<< "FAIL bake output", mode, actual, rgba[pixel+3] >>>;
        me.exit();
    }
    <<< "PASS bake or light mode", mode >>>;
    view.detachParent();
}
