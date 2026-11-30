@import "ModelSceneBridge.ck";

class ModelSceneEntry {
    Model3D model;
    ModelSceneBridge bridge;
    GScene scene;
    GCamera @ defaultCamera;
    float unitScale;

    fun int bind(Model3D source, float metersPerUnit) {
        if(source==null || !(metersPerUnit>=0.000001 && metersPerUnit<=1000000.0) ||
           !model.copyFrom(source) || !bridge.bind(model) || !bridge.bindViewComponents())
            return 0;
        metersPerUnit => unitScale;
        scene.camera() @=> defaultCamera;
        float cameraData[14];
        for(0 => int i; i<bridge.cameras.size(); i++) {
            if(model.exportCamera(i,cameraData)<0) return 0;
            bridge.cameras[i] @=> GCamera camera;
            camera.clip(cameraData[11]*unitScale,cameraData[12]*unitScale);
            if(cameraData[13]>0) camera.viewSize(2.0*cameraData[13]*unitScale/cameraData[10]);
        }
        bridge.root.sca(@(metersPerUnit,metersPerUnit,metersPerUnit));
        bridge.root --> scene;
        if(bridge.cameras.size()) scene.camera(bridge.cameras[0]);
        return 1;
    }
}

public class ModelSceneLibrary {
    ModelSceneEntry @ entries[0];

    fun GScene create(Model3D source, float metersPerUnit) {
        if(entries.size()>=256) return null;
        ModelSceneEntry entry;
        if(!entry.bind(source,metersPerUnit)) return null;
        entries << entry;
        return entry.scene;
    }

    fun int indexOf(GScene scene) {
        for(0 => int i; i<entries.size(); i++)
            if(entries[i].scene==scene) return i;
        return -1;
    }

    fun GScene duplicate(GScene scene) {
        indexOf(scene) => int index;
        if(index<0) return null;
        create(entries[index].model,entries[index].unitScale) @=> GScene copy;
        if(copy!=null) {
            copy.backgroundColor(scene.backgroundColor());
            copy.ambient(scene.ambient());
        }
        return copy;
    }

    fun int remove(GScene scene) {
        indexOf(scene) => int index;
        if(index<0) return 0;
        scene.camera(entries[index].defaultCamera);
        entries[index].bridge.clear();
        entries.erase(index);
        return 1;
    }
}
