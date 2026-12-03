// BLD-01.04: duplicate a scene and edit its background independently.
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
scene.backgroundColor(@(0.25,0.5,0.75));
library.duplicate(scene) @=> GScene copy;
check(copy!=null && copy.backgroundColor().x==0.25,"retain the source environment");
copy.backgroundColor(@(0.8,0.6,0.4));
check(scene.backgroundColor().x==0.25,"verify the scene state");
<<< "result",scene.backgroundColor(),copy.backgroundColor() >>>;
