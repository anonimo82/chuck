// BLD-18.01: extrude a letter outline with its interior opening.
@import "ModelIO";
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage glyph;
check(glyph.create(64,64) && glyph.addText("O","Sans",40,400,0,4,2,0xffffff,1),"shape a glyph with an interior counter");
check(glyph.textToPath(0),"convert the glyph into vector curves");
float xy[0];
int sizes[0];
for(0=>int subpath;subpath<glyph.pathSubpaths(0);subpath++) {
    if(glyph.pathSegments(0,subpath)==0) continue;
    float points[0];
    glyph.sampleClosedSubpath(0,subpath,8,points)=>int count;
    check(count>0,"measure the glyph contour");
    points.size(count*2);
    check(glyph.sampleClosedSubpath(0,subpath,8,points)==count,"sample an outline contour");
    sizes<<count;
    for(auto coordinate : points) xy<<coordinate;
}
check(sizes.size()==2,"retain the outline and inner counter");
Model3D mesh;

check(mesh.extrudeContours(xy,sizes,6.0),"extrude the two outline contours");
check(mesh.faces(0)>20 && 3*mesh.faces(0)==2*mesh.edges(0),"verify the geometry");
<<< "result",mesh.faces(0),mesh.edges(0) >>>;
