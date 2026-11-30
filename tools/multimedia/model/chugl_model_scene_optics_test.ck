@import "ChuGL";
@import "RasterIO";
@import "./ModelSceneOptics.ck";

fun void check(int passed, string label) {
    if(passed) <<< "PASS", label >>>;
    else <<< "FAIL", label >>>;
}

ModelSceneOptics.areaGrid(2.0,4.0,2,2,@(1.0,1.0,1.0),8.0,10.0) @=> GGen area;
check(area!=null && area.numChildren()==4 &&
      (area.child() $ GPointLight).intensity()==2.0, "point-grid emitter");
GPointLight pointLight;
GDirLight sun;
GSpotLight spot;
GScene scene;
pointLight --> scene;
sun --> scene;
spot --> scene;
scene.ambient(@(0.25,0.25,0.25));
check(pointLight.parent()==scene && sun.parent()==scene && spot.parent()==scene &&
      scene.ambient().x==0.25, "native lights and ambient");
GCamera camera;
check(ModelSceneOptics.perspective(camera,24.0,12.0,0.125,32.0) &&
      Math.fabs(camera.fov()-pi/2.0)<0.0001 && camera.clipNear()==0.125,
      "physical focal length conversion");
check(ModelSceneOptics.orthographic(camera,3.0,0.5,16.0) &&
      camera.mode()==GCamera.ORTHOGRAPHIC && camera.viewSize()==3.0 && camera.clipFar()==16.0 &&
      !ModelSceneOptics.perspective(camera,24.0,0.0,0.5,16.0), "orthographic clipping");
RasterImage faces[6], panorama;
for(0 => int i; i<faces.size(); i++) faces[i].importPixels(1,1,[i*30,0,0,255]);
int centerColor[4];
check(ModelSceneOptics.panorama(faces,panorama,1,1) && panorama.exportPixels(centerColor) &&
      centerColor[0]==120, "panorama center is +Z");
RasterImage focusStrip;
int focusedPixels[12];
check(focusStrip.importPixels(3,1,[0,0,0,255,255,0,0,255,0,0,0,255]) &&
      ModelSceneOptics.depthOfField(focusStrip,[1.0,2.0,2.0],1.0,1.0,2) &&
      focusStrip.exportPixels(focusedPixels) && focusedPixels[0]==0 &&
      focusedPixels[4]>0 && focusedPixels[4]<255 &&
      !ModelSceneOptics.depthOfField(focusStrip,[1.0],1.0,1.0,2), "depth-driven aperture blur");
