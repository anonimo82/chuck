// BLD-01.06: apply meters per source unit to a scene.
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
library.create(model,0.01) @=> GScene scene;
check(scene!=null && library.entries.size()==1,"create a scene with centimeter-sized units");
library.entries[0].bridge.root.sca()=>vec3 scale;
check(Math.fabs(scale.x-0.01)<0.00001 && scale.y==scale.x && scale.z==scale.x,"apply the same unit scale on all axes");
<<< "world scale per source unit",scale >>>;
