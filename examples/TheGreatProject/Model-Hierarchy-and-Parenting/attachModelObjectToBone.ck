// BLD-05.05: attach an accessory that follows a bone pose.
@import "../../../tools/multimedia/model/ModelSceneBridge.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D model;
check(model.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]) &&
      model.computeNormals(0) && model.setSkin(0,1,[1.0,1.0,1.0]),"create a skinned triangle");
ModelSceneBridge view;
check(view.bind(model),"materialize the skinned mesh");

view.boneAnchor(0,0) @=> GGen anchor;
check(anchor!=null,"attach an anchor to bone zero");
GGen accessory --> anchor;
accessory.posX(0.5);
check(model.setBonePose(0,0,2,0,0,0,0,0) && view.refresh(),"update the generated bone pose");
check(anchor.posWorld().x==2 && accessory.posWorld().x==2.5,"verify the result");
<<< "result",accessory.posWorld() >>>;
