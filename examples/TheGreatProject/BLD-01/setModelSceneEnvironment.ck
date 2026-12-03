// BLD-01.05: configure scene ambient lighting and background.
@import "../../../tools/multimedia/model/ModelSceneLibrary.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D model;
check(model.createBox(2,2,2) && model.computeNormals(0),"create a generated model with vertex normals");
ModelSceneLibrary library;
library.create(model,1.0) @=> GScene scene;
check(scene!=null,"materialize a scene snapshot");
scene.ambient(@(0.25,0.5,0.75));
scene.backgroundColor(@(0.125,0.25,0.5));
check(scene.ambient().y==0.5 && scene.backgroundColor().z==0.5,"verify the scene state");
<<< "result",scene.ambient(),scene.backgroundColor() >>>;
