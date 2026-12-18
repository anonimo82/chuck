// BLD-51.03: interpolate between two timed absolute shapes.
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
check(ModelShapeKeys.absolute(result,base,0,[raised,shifted],[0,0],[0.0,2.0],0.5),"sample one quarter of the timed interval");
check(result.vertexAt(0,0,1)==0.25 && result.vertexAt(0,0,2)==0.75,"verify the result");
<<< "result",result.vertexAt(0,0,1),result.vertexAt(0,0,2) >>>;
