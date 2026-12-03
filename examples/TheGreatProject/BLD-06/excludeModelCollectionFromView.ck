// BLD-06.03: exclude a nested collection from a model view.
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
ModelSceneCollection hidden;
check(hidden.addObject(block) && hidden.addObject(ball) &&
      exclude.addCollection(hidden),"exclude a collection containing both objects");
source.instantiateView(null,exclude) @=> GGen presented;
check(presented!=null && presented.numChildren()==0,"verify the result");
<<< "result",presented.numChildren() >>>;
