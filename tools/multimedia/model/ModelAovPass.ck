@import "ChuGL";
@import "./ModelSceneCollection.ck";

public class ModelAovPass {
    // Each override writes the selected AOV through its fragment shader.
    fun static GGen build(GMesh meshes[], Material overrides[]) {
        if(meshes==null || overrides==null || meshes.size()<1 ||
           meshes.size()>4096 || meshes.size()!=overrides.size()) return null;
        GGen @ selected[0];
        for(0 => int i; i<meshes.size(); i++) {
            meshes[i] @=> GMesh mesh;
            if(mesh==null || mesh.geometry()==null || overrides[i]==null ||
               ModelSceneCollection.objectIndex(selected,mesh)>=0) return null;
            selected << mesh;
        }
        return ModelSceneCollection.instantiateSelection(selected,overrides);
    }

    fun static int configure(ScenePass pass, GScene scene, GCamera camera, Texture target) {
        if(pass==null || scene==null || camera==null || target==null ||
           target.width()<1 || target.height()<1) return 0;
        camera.parent() @=> GGen parent;
        for(0 => int depth; parent!=null && depth<1024; depth++) {
            if(parent==scene) {
                pass.scene(scene,camera);
                pass.msaa(0);
                pass.colorOutput(target);
                return 1;
            }
            parent.parent() @=> parent;
        }
        return 0;
    }
}
