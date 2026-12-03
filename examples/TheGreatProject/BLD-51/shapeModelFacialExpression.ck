// BLD-51.04: drive a mouth corner with a synthetic facial shape key.
@import "../../../tools/multimedia/model/ModelShapeKeys.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D base,shifted,result;
check(base.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create the base geometry");
check(shifted.displaceFrom(base,0,[@(0,1,0),@(0,0,0),@(0,0,0)],1),"build two topology-compatible target meshes");
// Vertex zero stands for a mouth corner. The other vertices stay fixed.
check(ModelShapeKeys.relative(result,base,0,[shifted],[0],[0.6]),"apply sixty-percent smile weight");
check(Math.fabs(result.vertexAt(0,0,1)-0.6)<0.00001 && result.vertexAt(0,2,1)==1,"verify the result");
<<< "result",result.vertexAt(0,0,1),result.vertexAt(0,2,1) >>>;
