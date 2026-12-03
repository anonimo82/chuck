// BLD-51.05: apply a corrective rest-space shape before the existing bone pose.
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
check(base.setSkin(0,1,[1.0,1.0,1.0]) &&
      base.setBonePose(0,0,0,0,0,0,0,90),"rotate the base skeleton");
check(ModelShapeKeys.relative(result,base,0,[shifted],[0],[0.5]),"apply the correction before skinning");
float posed[9];
check(result.exportPosedVertices(0,posed),"sample the corrected posed geometry");
check(result.bones(0)==1 && result.vertexAt(0,0,1)==0.5 && Math.fabs(posed[0]+0.5)<0.00001,"verify the result");
<<< "result",result.vertexAt(0,0,1),posed[0] >>>;
