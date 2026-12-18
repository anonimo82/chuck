// BLD-34.04: derive planar UV coordinates from a world transform.
@import "../../../tools/multimedia/model/ModelSceneBridge.ck";
@import "../../../tools/multimedia/model/ModelUVLayout.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create a planar triangle");

GGen parent,node;
node --> parent;
parent.posX(4);
node.posY(2);
float frame[12],coords[6];
check(ModelSceneBridge.worldAffine(node,frame) &&
      ModelUVLayout.project(mesh,0,0,frame) && mesh.exportUV(0,coords),"project through the node world-frame matrix");
check(coords[0]==4 && coords[1]==2 && mesh.vertexAt(0,0,0)==0,"verify the result");
<<< "result",coords[0],coords[1] >>>;
