// BLD-23.03: convert field samples into vertex color and displacement.
@import "../../../tools/multimedia/model/ModelProceduralField.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

class Slope extends ModelProceduralField {
    fun float value(vec3 point) { return point.x*0.5; }
}
Slope slope;
Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");

Model3D result;
check(slope.apply(mesh,0,result,@(0,0,2),@(0,0,1,1),@(1,0,0,1)),"apply the scalar field to two attributes");
float colors[12];
check(result.exportColors(0,colors),"read the generated RGBA values");
check(colors[2]==1 && colors[4]==1 && result.vertexAt(0,1,2)==2,"verify the result");
<<< "result",colors[2],colors[4],result.vertexAt(0,1,2) >>>;
