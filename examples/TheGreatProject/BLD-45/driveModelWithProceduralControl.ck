// BLD-45.04: map a procedural oscillator sample onto a transform axis.
@import "../../../tools/multimedia/model/ModelCurveDriver.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createBox(1,1,1),"create a generated model");

for(0=>int i;i<3;i++) {
    2*Math.sin(i*pi/2)=>float displacement;
    mesh.x(displacement);
    if(i==1) check(mesh.x()==2,"verify the oscillation crest");
    <<< "sample and X translation",i,mesh.x() >>>;
}
