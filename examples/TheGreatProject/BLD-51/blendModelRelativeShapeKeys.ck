// BLD-51.02: combine independent relative shape deltas.
@import "../../../tools/multimedia/model/ModelShapeKeys.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D base,raised,shifted,result;
check(base.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create the base geometry");
check(raised.displaceFrom(base,0,[@(0,0,1),@(0,0,0),@(0,0,0)],1) &&
      shifted.displaceFrom(base,0,[@(0,1,0),@(0,0,0),@(0,0,0)],1),"build two topology-compatible target meshes");
check(ModelShapeKeys.relative(result,base,0,[raised,shifted],[0,0],[0.5,0.25]),"accumulate two weighted offsets");
check(result.vertexAt(0,0,1)==0.25 && result.vertexAt(0,0,2)==0.5,"verify the result");
<<< "result",result.vertexAt(0,0,1),result.vertexAt(0,0,2) >>>;
