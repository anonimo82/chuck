// BLD-03.04: build a separate collection instance.
@import "../../../tools/multimedia/model/ModelSceneCollection.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelSceneCollection group;
CubeGeometry geometry;
PhongMaterial material;
GMesh mesh(geometry,material);
check(group.addObject(mesh),"register the mesh");
group.instantiateMeshes() @=> GGen instance;
check(instance!=null && instance.numChildren()==1,"materialize an instance root");
instance.child() $ GMesh @=> GMesh copy;
check(copy!=mesh && copy.geometry()==geometry,"verify the scene state");
<<< "result",instance.numChildren(),copy.geometry().indices().size() >>>;
