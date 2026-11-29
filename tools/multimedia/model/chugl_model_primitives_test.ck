@import "ModelGeometryBridge.ck";

fun void check(int condition, string label) {
    if(!condition) {
        <<< "FAIL", label >>>;
        me.exit();
    }
    <<< "PASS", label >>>;
}

CubeGeometry cube;
SphereGeometry uvSphere;
CylinderGeometry cylinder;
TorusGeometry torus;
PlaneGeometry plane;
PlaneGeometry grid(2.0,1.0,3,2);
check(cube.positions().size()>0 && cube.indices().size()==36, "cube");
check(uvSphere.positions().size()>0 && uvSphere.indices().size()>0, "UV sphere");
check(cylinder.radiusTop()>0 && cylinder.radiusBottom()>0 &&
      cylinder.indices().size()>0, "cylinder");
check(torus.positions().size()>0 && torus.indices().size()>0, "torus");
check(plane.positions().size()==4 && plane.indices().size()==6, "plane");
check(grid.positions().size()==12 && grid.indices().size()==36, "subdivided grid");

CylinderGeometry cone(0.0,1.0,2.0,12,1,0,0.0,2*pi);
0 => int apex;
0 => int base;
for(auto point : cone.positions()) {
    if(Math.fabs(point.y-1.0)<0.00001 &&
       Math.fabs(point.x)+Math.fabs(point.z)<0.00001) 1 => apex;
    if(Math.fabs(point.y+1.0)<0.00001) 1 => base;
}
check(cone.radiusTop()==0.0 && apex && base && cone.indices().size()>0,
      "capped cone from cylinder geometry");

Model3D model;
ModelGeometryBridge bridge;
check(model.createIcosphere(2.0,2) && bridge.bind(model,0) &&
      bridge.geometry.positions().size()==162 && bridge.geometry.indices().size()==960,
      "icosphere uploads through existing bridge");
