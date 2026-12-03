// BLD-30.06: set a color emitted by a generated material.
@import "../../../tools/multimedia/model/ModelMaterialBridge.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create a planar triangle");

check(mesh.setPbrMaterial(0,@(0.25,0.5,0.75),0.000,0.500,@(0.25,0.5,0.75)),"set the generated material properties");
ModelMaterialBridge material;
check(material.bind(mesh,0),"bind the generated material to ChuGL");
material.material.emissive()=>vec3 emitted;
check(emitted==@(0.25,0.5,0.75),"verify the result");
<<< "result",emitted >>>;
