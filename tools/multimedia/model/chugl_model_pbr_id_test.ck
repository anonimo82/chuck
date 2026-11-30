@import "ChuGL";
@import "ModelIO";
@import "./ModelMaterialBridge.ck";
@import "./ModelObjectIdView.ck";

fun void check(int passed, string label) {
    if(passed) <<< "PASS", label >>>;
    else <<< "FAIL", label >>>;
}

Model3D model;
ModelMaterialBridge bridge;
check(model.createBox(1.0,1.0,1.0) &&
      model.setPbrMaterial(0,@(0.25,0.5,0.75),0.5,0.25,@(0.125,0.25,0.5)) &&
      bridge.bind(model,0), "PBR bind");
check(bridge.material.color().z==0.75 && bridge.material.metallic()==0.5 &&
      bridge.material.roughness()==0.25 && bridge.material.emissive().x==0.125,
      "PBR values reach ChuGL");
GGen parent;
parent.pos(@(2.0,3.0,4.0));
CubeGeometry geometry;
GMesh source(geometry,bridge.material);
source.pos(@(0.5,0.0,0.0));
source --> parent;
GMesh selected[1];
source @=> selected[0];
ModelObjectIdView.build(selected,[0x123456]) @=> GGen view;
check(view!=null && view.numChildren()==1 && view.child().numChildren()==1, "ID view structure");
if(view==null || view.numChildren()!=1 || view.child().numChildren()!=1) me.exit();
view.child().child() $ GMesh @=> GMesh copy;
check(copy.geometry()==source.geometry() && copy.material().typeOfInstance()==FlatMaterial.typeOf(),
      "geometry shared and material overridden");
copy.material() $ FlatMaterial @=> FlatMaterial idMaterial;
check(ModelObjectIdView.decode(idMaterial.color())==0x123456 &&
      ModelObjectIdView.decode(ModelObjectIdView.color(0xffffff))==0xffffff,
      "ID color round-trip");
check((copy.posWorld()-source.posWorld()).magnitude()<0.0001 &&
      source.material()==bridge.material && source.parent()==parent, "source appearance and placement");
check(ModelObjectIdView.build(selected,[0])==null &&
      ModelObjectIdView.decode(@(-1.0,0.0,0.0))==(-1), "reject invalid identifiers");
