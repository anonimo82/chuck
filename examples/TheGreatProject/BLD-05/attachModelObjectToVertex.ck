// BLD-05.06: use an anchor that follows a deformed vertex.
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

view.vertexAnchor(0,1) @=> GGen anchor;
check(anchor!=null && anchor.pos().x==1,"attach to vertex one");
check(model.setBonePose(0,0,2,0,0,0,0,0) && view.refresh(),"deform the skinned triangle");
check(anchor.posWorld().x==3 && model.vertexAt(0,1,0)==1,"verify the result");
<<< "result",anchor.posWorld() >>>;
