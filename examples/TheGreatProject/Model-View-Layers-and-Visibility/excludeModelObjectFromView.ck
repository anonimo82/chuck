// BLD-06.02: exclude one mesh by object identity.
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
check(exclude.addObject(ball),"mark the sphere excluded");
source.instantiateView(null,exclude) @=> GGen presented;
check(presented!=null && presented.numChildren()==1,"build the filtered view");
presented.child() $ GMesh @=> GMesh visible;
check(visible!=null && visible.geometry()==cube,"verify the result");
<<< "result",presented.numChildren() >>>;
