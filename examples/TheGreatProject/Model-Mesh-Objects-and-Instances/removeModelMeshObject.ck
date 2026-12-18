// BLD-02.02: detach an object from a model view.
@import "../../../tools/multimedia/model/ModelSceneBridge.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D model;
check(model.createBox(2,2,2) && model.computeNormals(0),"create a generated model with vertex normals");
ModelSceneBridge view;
check(view.bind(model) && view.instances.size()==1,"bind a model as a mesh object");
view.instances[0] @=> GMesh mesh;
check(view.removeInstance(0),"remove the registered mesh instance");
check(mesh.parent()==null && view.instances.size()==0,"verify the scene state");
<<< "result",view.instances.size() >>>;
