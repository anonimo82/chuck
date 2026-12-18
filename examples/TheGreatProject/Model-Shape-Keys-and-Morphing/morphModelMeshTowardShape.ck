// BLD-51.01: morph a mesh halfway toward a compatible shape.
@import "../../../tools/multimedia/model/ModelShapeKeys.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D base,raised,result;
check(base.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create the base geometry");
check(raised.displaceFrom(base,0,[@(0,0,1),@(0,0,0),@(0,0,0)],1),"build two topology-compatible target meshes");
check(ModelShapeKeys.relative(result,base,0,[raised],[0],[0.5]),"blend toward a raised corner");
check(result.vertexAt(0,0,2)==0.5 && base.vertexAt(0,0,2)==0,"verify the result");
<<< "result",result.vertexAt(0,0,2),base.vertexAt(0,0,2) >>>;
