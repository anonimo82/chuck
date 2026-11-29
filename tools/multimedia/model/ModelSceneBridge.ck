@import "ModelIO";
@import "ChuGL";
@import "ModelGeometryBridge.ck";
@import "ModelMaterialBridge.ck";

class ModelVertexAnchor {
    GGen node;
    GMesh @ instance;
    ModelGeometryBridge @ view;
    int vertex;

    fun void refresh() {
        3*vertex => int offset;
        node.pos(@(view.positions[offset],view.positions[offset+1],view.positions[offset+2]));
    }
}

// A scene snapshot with one GGen per source node and one GMesh per attachment.
// Rebind after replacing the model or editing topology.
public class ModelSceneBridge {
    Model3D @ source;
    GGen root;
    GGen @ nodes[0];
    GMesh @ instances[0];
    int instanceResources[0];
    ModelGeometryBridge @ geometryViews[0];
    ModelMaterialBridge @ appearances[0];
    GCamera @ cameras[0];
    GLight @ lights[0];
    GGen @ boneAnchors[0];
    ModelVertexAnchor @ vertexAnchors[0];
    float trs[10];
    int ready;

    fun void clear() {
        clearViewComponents();
        for(auto anchor : boneAnchors) anchor.detachParent();
        for(auto anchor : vertexAnchors) anchor.node.detachParent();
        boneAnchors.clear();
        vertexAnchors.clear();
        root.detachChildren();
        root.detachParent();
        nodes.clear();
        instances.clear();
        instanceResources.clear();
        geometryViews.clear();
        appearances.clear();
        null @=> source;
        0 => ready;
    }

    fun void clearViewComponents() {
        for(auto camera : cameras) camera.detachParent();
        for(auto light : lights) light.detachParent();
        cameras.clear();
        lights.clear();
    }

    fun int removeInstance(int index) {
        if(!ready || index<0 || index>=instances.size() ||
            instances.size()!=instanceResources.size()) return 0;
        instanceResources[index] => int slot;
        if(slot<0 || slot>=geometryViews.size() || slot>=appearances.size() ||
            instances[index]==null) return 0;

        instances[index] @=> GMesh instance;
        for(vertexAnchors.size()-1 => int i; i>=0; i--) {
            if(vertexAnchors[i].instance!=instance) continue;
            vertexAnchors[i].node.detachParent();
            vertexAnchors.erase(i);
        }
        instance.detachParent();
        instances.erase(index);
        instanceResources.erase(index);
        for(auto remainingSlot : instanceResources)
            if(remainingSlot==slot) return 1;

        geometryViews.erase(slot);
        appearances.erase(slot);
        for(0 => int i; i<instanceResources.size(); i++)
            if(instanceResources[i]>slot) instanceResources[i]--;
        return 1;
    }

    fun GGen boneAnchor(int mesh, int bone) {
        if(!ready || source==null || source.nodes()!=nodes.size() ||
            boneAnchors.size()>=4096) return null;
        source.boneNodeIndex(mesh,bone) => int index;
        if(index<0 || index>=nodes.size()) return null;
        GGen anchor --> nodes[index];
        boneAnchors << anchor;
        return anchor;
    }

    fun GGen vertexAnchor(int instanceIndex, int vertex) {
        if(!ready || source==null || instanceIndex<0 || instanceIndex>=instances.size() ||
            instanceResources.size()!=instances.size() || vertexAnchors.size()>=4096)
            return null;
        instanceResources[instanceIndex] => int slot;
        if(slot<0 || slot>=geometryViews.size()) return null;
        geometryViews[slot] @=> ModelGeometryBridge view;
        if(vertex<0 || vertex>=view.vertexCount) return null;
        ModelVertexAnchor anchor;
        instances[instanceIndex] @=> anchor.instance;
        view @=> anchor.view;
        vertex => anchor.vertex;
        anchor.refresh();
        anchor.node --> anchor.instance;
        vertexAnchors << anchor;
        return anchor.node;
    }

    fun int bindViewComponents() {
        if(!ready || source==null || source.nodes()!=nodes.size()) return 0;
        source.cameras() => int cameraCount;
        source.lights() => int lightCount;
        if(cameraCount<0 || cameraCount>256 || lightCount<0 || lightCount>256) return 0;

        GCamera @ stagedCameras[0];
        GLight @ stagedLights[0];
        int cameraParents[0], lightParents[0];
        float cameraData[14], lightData[15];
        for(0 => int i; i<cameraCount; i++) {
            source.exportCamera(i,cameraData) => int parentIndex;
            if(parentIndex<0 || parentIndex>=nodes.size()) return 0;
            @(cameraData[0],cameraData[1],cameraData[2]) => vec3 position;
            @(cameraData[3],cameraData[4],cameraData[5]) => vec3 direction;
            @(cameraData[6],cameraData[7],cameraData[8]) => vec3 up;
            @(direction.y*up.z-direction.z*up.y, direction.z*up.x-direction.x*up.z,
                direction.x*up.y-direction.y*up.x) => vec3 cross;
            if(cross.x==0 && cross.y==0 && cross.z==0) return 0;
            cameraData[10] => float aspect;
            if(aspect<0 || cameraData[11]<=0 || cameraData[12]<=cameraData[11]
                || cameraData[13]<0) return 0;
            GCamera camera;
            camera.pos(position);
            camera.lookAt(position+direction,up);
            camera.clip(cameraData[11],cameraData[12]);
            if(aspect>0) camera.aspect(aspect);
            if(cameraData[13]>0) {
                if(aspect<=0) return 0;
                camera.orthographic();
                camera.viewSize(2.0*cameraData[13]/aspect);
            } else {
                if(cameraData[9]<=0 || cameraData[9]>=pi) return 0;
                if(aspect==0) 1.0 => aspect;
                camera.fov(2.0*Math.atan(Math.tan(cameraData[9]*0.5)/aspect));
            }
            stagedCameras << camera;
            cameraParents << parentIndex;
        }

        for(0 => int i; i<lightCount; i++) {
            source.exportLight(i,lightData) => int parentIndex;
            if(parentIndex<0 || parentIndex>=nodes.size()) return 0;
            lightData[0] $ int => int kind;
            GLight @ light;
            if(kind==1) new GDirLight @=> light;
            else if(kind==2) new GPointLight @=> light;
            else if(kind==3) {
                if(lightData[13]<0 || lightData[14]<=lightData[13] || lightData[14]>pi) return 0;
                GSpotLight spot;
                spot.angleMax(lightData[14]);
                spot.angleMin(lightData[13]);
                spot @=> light;
            } else return 0;
            @(lightData[1],lightData[2],lightData[3]) => vec3 position;
            if(kind!=1) light.pos(position);
            if(kind!=2) {
                @(lightData[4],lightData[5],lightData[6]) => vec3 direction;
                if(direction.x==0 && direction.y==0 && direction.z==0) return 0;
                @(0,1,0) => vec3 up;
                if(direction.x==0 && direction.z==0) @(1,0,0) => up;
                light.lookAt(light.pos()+direction,up);
            }
            light.color(@(lightData[7],lightData[8],lightData[9]));
            stagedLights << light;
            lightParents << parentIndex;
        }

        clearViewComponents();
        for(0 => int i; i<stagedCameras.size(); i++) {
            stagedCameras[i] --> nodes[cameraParents[i]];
            cameras << stagedCameras[i];
        }
        for(0 => int i; i<stagedLights.size(); i++) {
            stagedLights[i] --> nodes[lightParents[i]];
            lights << stagedLights[i];
        }
        return 1;
    }

    fun static void applyTransform(GGen node, float v[]) {
        node.pos(@(v[0],v[1],v[2]));
        node.sca(@(v[7],v[8],v[9]));
        node.rot(@(0,0,0));
        Math.sqrt(v[3]*v[3]+v[4]*v[4]+v[5]*v[5]) => float len;
        if(len > 0.00000001) {
            node.rotateOnLocalAxis(@(v[3]/len,v[4]/len,v[5]/len),
                2.0*Math.atan2(len,v[6]));
        }
    }

    fun static int worldAffine(GGen node, float matrix[]) {
        if(node==null || matrix==null || matrix.size()!=12) return 0;
        node.posLocalToWorld(@(0,0,0)) => vec3 origin;
        node.posLocalToWorld(@(1,0,0))-origin => vec3 xAxis;
        node.posLocalToWorld(@(0,1,0))-origin => vec3 yAxis;
        node.posLocalToWorld(@(0,0,1))-origin => vec3 zAxis;
        xAxis.x => matrix[0]; yAxis.x => matrix[1]; zAxis.x => matrix[2]; origin.x => matrix[3];
        xAxis.y => matrix[4]; yAxis.y => matrix[5]; zAxis.y => matrix[6]; origin.y => matrix[7];
        xAxis.z => matrix[8]; yAxis.z => matrix[9]; zAxis.z => matrix[10]; origin.z => matrix[11];
        return 1;
    }

    fun static int reparentPreservingWorld(GGen node, GGen newParent) {
        if(node==null || node.isa(GScene)) return 0;
        if(node.parent()==newParent) return 1;
        newParent @=> GGen cursor;
        while(cursor!=null) {
            if(cursor==node) return 0;
            cursor.parent() @=> cursor;
        }
        float world[12], local[10];
        [1.0,0.0,0.0,0.0, 0.0,1.0,0.0,0.0, 0.0,0.0,1.0,0.0] @=> float parent[];
        worldAffine(node,world);
        if(newParent!=null) worldAffine(newParent,parent);
        if(!ModelIO.relativeTransform(world,parent,local)) return 0;
        node.detachParent();
        applyTransform(node,local);
        if(newParent!=null) node --> newParent;
        return 1;
    }

    fun int bind(Model3D model) {
        return bind(model,0);
    }

    fun int bind(Model3D model, int shareStaticMeshes) {
        if(shareStaticMeshes!=0 && shareStaticMeshes!=1) return 0;
        clear();
        if(model == null) return 0;
        model.nodes() => int count;
        if(count < 1 || count > 4096) return 0;
        // A nonzero slot identifies resources already uploaded for this mesh.
        int sharedResources[0];
        for(0 => int i; i<count; i++) {
            if(!model.exportNodeTRS(i,trs)) { clear(); return 0; }
            GGen node;
            applyTransform(node,trs);
            model.nodeParent(i) => int parentIndex;
            if(i==0 && parentIndex==-1) node --> root;
            else if(parentIndex>=0 && parentIndex<i) node --> nodes[parentIndex];
            else { clear(); return 0; }
            nodes << node;
            model.nodeMeshes(i) => int attached;
            if(attached<0 || attached>4096-instances.size()) { clear(); return 0; }
            for(0 => int j; j<attached; j++) {
                model.nodeMeshAt(i,j) => int index;
                shareStaticMeshes && model.bones(index)==0 => int share;
                0 => int resource;
                string key;
                if(share) {
                    Std.itoa(index) => key;
                    sharedResources[key] => resource;
                }
                if(!resource) {
                    ModelGeometryBridge view;
                    ModelMaterialBridge appearance;
                    if(!view.bind(model,index) || !appearance.bind(model,index)) { clear(); return 0; }
                    appearance.loadExternalTexture(model,index);
                    geometryViews << view;
                    appearances << appearance;
                    geometryViews.size() => resource;
                    if(share) resource => sharedResources[key];
                }
                resource-1 => int slot;
                GMesh mesh(geometryViews[slot].geometry,appearances[slot].activeMaterial()) --> node;
                instances << mesh;
                instanceResources << slot;
            }
        }
        model @=> source;
        1 => ready;
        return 1;
    }

    fun int refresh() {
        if(!ready || source==null || source.nodes()!=nodes.size()) return 0;
        // Stage transforms before applying any of them.
        float staged[nodes.size()*10];
        for(0 => int i; i<nodes.size(); i++) {
            if(!source.exportNodeTRS(i,trs)) return 0;
            for(0 => int j; j<10; j++) trs[j] => staged[i*10+j];
        }
        for(0 => int i; i<geometryViews.size(); i++)
            if(!geometryViews[i].refresh()) return 0;
        for(0 => int i; i<nodes.size(); i++) {
            for(0 => int j; j<10; j++) staged[i*10+j] => trs[j];
            applyTransform(nodes[i],trs);
        }
        for(auto anchor : vertexAnchors) anchor.refresh();
        return 1;
    }
}
