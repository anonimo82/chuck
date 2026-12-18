// BLD-30.05: build a separate scene view for an optical slab.
@import "../../../tools/multimedia/model/ModelTransmissionView.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

PlaneGeometry geometry;
PBRMaterial material;
GMesh slab(geometry,material);
// The real input is the earlier opaque pass. A white texture isolates setup here.
ModelTransmissionView.build(slab,Texture.whitePixel(),1.5,0.7,0.25,@(0.8,0.9,1)) @=> GGen view;
check(view!=null && view.numChildren()==1,"build the transmission pass");
view.child() $ GMesh @=> GMesh transmitted;
check(transmitted!=null && transmitted.geometry()==geometry && transmitted.material()!=material,"verify the result");
<<< "result",view.numChildren() >>>;
