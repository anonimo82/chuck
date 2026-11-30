@import "ChuGL";
@import "./ModelSceneCollection.ck";

public class ModelObjectIdView {
    // RGB is the linear representation of a 24-bit ID. Zero is background.
    fun static vec3 color(int id) {
        if(id<0 || id>0xffffff) return @(-1.0,-1.0,-1.0);
        return @((id/65536)/255.0,((id/256)%256)/255.0,(id%256)/255.0);
    }

    fun static int decode(vec3 rgb) {
        if(!(rgb.x>=0.0 && rgb.x<=1.0 && rgb.y>=0.0 && rgb.y<=1.0 &&
             rgb.z>=0.0 && rgb.z<=1.0)) return -1;
        return (Math.round(rgb.x*255.0) $ int)*65536+
               (Math.round(rgb.y*255.0) $ int)*256+(Math.round(rgb.z*255.0) $ int);
    }

    fun static GGen build(GMesh meshes[], int ids[]) {
        if(meshes==null || ids==null || meshes.size()<1 ||
           meshes.size()>4096 || ids.size()!=meshes.size()) return null;
        GGen @ selected[0];
        Material @ overrides[0];
        for(0 => int i; i<meshes.size(); i++) {
            meshes[i] @=> GMesh mesh;
            if(mesh==null || mesh.geometry()==null || mesh.material()==null ||
               ids[i]<1 || ids[i]>0xffffff ||
               ModelSceneCollection.objectIndex(selected,mesh)>=0) return null;
            FlatMaterial flat(color(ids[i]));
            flat.cullMode(mesh.material().cullMode());
            flat.topology(mesh.material().topology());
            selected << mesh;
            overrides << flat;
        }
        return ModelSceneCollection.instantiateSelection(selected,overrides);
    }
}
