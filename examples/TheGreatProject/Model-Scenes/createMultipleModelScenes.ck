// BLD-01.03: keep two independently managed scenes.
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
library.create(model,2.0) @=> GScene alternate;
check(alternate!=null && alternate!=scene && library.indexOf(alternate)==1,"verify the scene state");
<<< "result",library.indexOf(scene),library.indexOf(alternate) >>>;
