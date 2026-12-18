// BLD-06.04: show one mesh in isolation without changing the source collection.
@import "../../../tools/multimedia/model/ModelSceneCollection.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelSceneCollection source,include,exclude;
CubeGeometry cube;
SphereGeometry sphere;
PhongMaterial material;
GMesh block(cube,material),ball(sphere,material);
check(source.addObject(block) && source.addObject(ball),"register two candidate meshes");
check(include.addObject(block),"choose the mesh to isolate");
source.instantiateView(include,null) @=> GGen solo;
source.instantiateView(null,null) @=> GGen allMeshes;
check(solo!=null && allMeshes!=null && solo.numChildren()==1 && allMeshes.numChildren()==2,"verify the result");
<<< "result",solo.numChildren(),allMeshes.numChildren() >>>;
