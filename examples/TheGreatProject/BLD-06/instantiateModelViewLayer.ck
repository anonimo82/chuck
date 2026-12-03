// BLD-06.01: materialize a programmatically selected view layer.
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
check(include.addObject(ball),"include just the sphere");
source.instantiateView(include,null) @=> GGen layer;
check(layer!=null && layer.numChildren()==1,"build the selected view layer");
layer.child() $ GMesh @=> GMesh visible;
check(visible!=null && visible.geometry()==sphere,"verify the result");
<<< "result",layer.numChildren() >>>;
