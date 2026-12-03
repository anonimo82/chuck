// BLD-48.01: create bones for a generated skinned mesh.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D rig;
check(rig.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create the skin mesh");

check(rig.setSkin(0,2,[1.0,0.0,0.5,0.5,0.0,1.0]),"generate two mesh-local bones and their bind-pose weights");
check(rig.bones(0)==2 && rig.boneNodeIndex(0,0)>=0 && rig.boneNodeIndex(0,1)>=0,"verify the result");
<<< "result",rig.bones(0),rig.boneNodeIndex(0,1) >>>;
