// BLD-02.03: make an independent copy of editable mesh data.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D model;
check(model.createBox(2,2,2),"create a generated model");
Model3D clone;
check(clone.copyFrom(model),"copy the mesh and attributes");
model.vertexAt(0,0,0)=>float originalX;
check(clone.setVertex(0,5,0,0),"edit the copied mesh");
check(model.vertexAt(0,0,0)==originalX && clone.vertexAt(0,0,0)==5,"verify the scene state");
<<< "result",originalX,clone.vertexAt(0,0,0) >>>;
