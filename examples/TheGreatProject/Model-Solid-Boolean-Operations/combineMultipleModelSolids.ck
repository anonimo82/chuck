// BLD-14.04: unite three overlapping solids in one operation.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

fun float volume(Model3D mesh) {
    int triangles[mesh.faces(0)*3];
    if(!mesh.exportTriangles(0,triangles)) return -1.0;
    0.0=>float signed;
    for(0=>int i;i<triangles.size();3+=>i) {
        vec3 points[3];
        for(0=>int k;k<3;k++) {
            triangles[i+k]=>int vertex;
            @(mesh.vertexAt(0,vertex,0),mesh.vertexAt(0,vertex,1),mesh.vertexAt(0,vertex,2))=>points[k];
        }
        points[0].dot(points[1].cross(points[2]))/6.0+=>signed;
    }
    return Math.fabs(signed);
}
Model3D mesh,firstSolid,otherSolid,lastSolid;
[0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0,
 0.0,0.0,2.0,2.0,0.0,2.0,2.0,2.0,2.0,0.0,2.0,2.0] @=> float vertices[];
[4,4,4,4,4,4] @=> int sizes[];
[3,2,1,0,4,5,6,7,0,1,5,4,1,2,6,5,2,3,7,6,3,0,4,7] @=> int corners[];

check(mesh.solidBooleansAvailable(),"load a ModelIO build with the optional solid boolean backend");
check(firstSolid.createPolygonMesh(vertices,sizes,corners),"create the first closed cube");
for(0=>int i;i<vertices.size();3+=>i) 1.0+=>vertices[i];
check(otherSolid.createPolygonMesh(vertices,sizes,corners),"create another cube offset by one unit");
for(0=>int i;i<vertices.size();3+=>i) 1.0+=>vertices[i];
check(lastSolid.createPolygonMesh(vertices,sizes,corners),"create a third overlapping cube");
Model3D @ operands[0];
operands<<firstSolid<<otherSolid<<lastSolid;
check(mesh.solidBooleanFrom(operands,[0,0,0],0)==1,"compute the solid boolean");
check(Math.fabs(volume(mesh)-16.0)<0.0001,"verify the geometry");
<<< "mesh result",volume(mesh),mesh.faces(0) >>>;
