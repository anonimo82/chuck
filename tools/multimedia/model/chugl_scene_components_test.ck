@import "ModelSceneBridge.ck";

fun void check(int condition, string label) {
    if(!condition) {
        <<< "FAIL", label >>>;
        me.exit();
    }
    <<< "PASS", label >>>;
}

Model3D model;
check(model.load("scene.gltf"), "load scene fixture");
ModelSceneBridge bridge;
check(bridge.bind(model) && bridge.bindViewComponents(), "bind view components");
check(bridge.cameras.size()==1 && bridge.lights.size()==1, "component counts");
bridge.cameras[0] @=> GCamera camera;
bridge.lights[0] $ GSpotLight @=> GSpotLight spot;
check(camera.parent()==bridge.nodes[2] && spot.parent()==bridge.nodes[3],
      "camera and light hierarchy");
check(Math.fabs(camera.fov()-0.8)<0.00001 && Math.fabs(camera.aspect()-1.5)<0.00001,
      "perspective vertical field of view");
check(Math.fabs(camera.clipNear()-0.1)<0.00001 && camera.clipFar()==30.0,
      "camera clipping");
check(Math.fabs(spot.angleMin()-0.15)<0.00001 && Math.fabs(spot.angleMax()-0.5)<0.00001,
      "spot cone");
check(spot.color().x==1.0 && spot.color().y==0.5 && spot.color().z==2.0,
      "light color and intensity");
check(camera.forward().z < -0.9999 && spot.forward().z < -0.9999,
      "component orientation");
check(model.sampleAnimation(0,1.0,0) && bridge.refresh(), "refresh ancestor pose");
check(Math.fabs(camera.posWorld().x-1.0)<0.00001 && camera.posWorld().z==3.0,
      "camera follows animated parent");
check(Math.fabs(spot.posWorld().x-1.0)<0.00001, "light follows animated parent");
check(bridge.bindViewComponents() && bridge.cameras[0]!=camera &&
      camera.parent()==null && spot.parent()==null, "replace previous components");
bridge.cameras[0] @=> camera;
bridge.clear();
check(camera.parent()==null && bridge.cameras.size()==0 && bridge.lights.size()==0,
      "clear view components");
