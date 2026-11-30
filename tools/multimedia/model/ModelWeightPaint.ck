@import "ModelIO";
@import "./ModelSculptMask.ck";

public class ModelWeightPaint {
    // Select a stable top four before ModelIO normalizes and commits.
    fun static void limitInfluences(float weights[], int vertices, int bones) {
        if(bones<=4) return;
        for(0 => int i; i<vertices; i++) {
            i*bones => int offset;
            int kept[bones];
            for(0 => int slot; slot<4 && slot<bones; slot++) {
                -1 => int best;
                for(0 => int j; j<bones; j++) {
                    if(kept[j]) continue;
                    if(best<0 || weights[offset+j]>weights[offset+best]) j => best;
                }
                1 => kept[best];
            }
            for(0 => int j; j<bones; j++) if(!kept[j]) 0.0 => weights[offset+j];
        }
    }

    fun static int blend(Model3D model, int mesh, float target[], float coverage[]) {
        if(model==null || target==null || !ModelSculptMask.valid(coverage)) return 0;
        model.meshVertices(mesh) => int vertices;
        model.bones(mesh) => int bones;
        if(vertices!=coverage.size() || bones<1 || bones>64 || vertices*bones>16000000 ||
           target.size()!=vertices*bones) return 0;
        float weights[vertices*bones];
        if(!model.exportWeights(mesh,weights)) return 0;
        for(0 => int i; i<vertices; i++) {
            0.0 => float mass;
            for(0 => int j; j<bones; j++) {
                target[i*bones+j] => float value;
                if(!(value>=0.0 && value<=1.0)) return 0;
                value +=> mass;
            }
            if(mass<=0.0 && coverage[i]>0.0) return 0;
            if(coverage[i]>0.0)
                for(0 => int j; j<bones; j++)
                    (target[i*bones+j]/mass-weights[i*bones+j])*coverage[i] +=> weights[i*bones+j];
        }
        limitInfluences(weights,vertices,bones);
        return model.setSkinWeights(mesh,weights);
    }

    fun static int paint(Model3D model, int mesh, int bone, float coverage[]) {
        if(model==null || !ModelSculptMask.valid(coverage)) return 0;
        model.bones(mesh) => int bones;
        if(bones<1 || bones>64 || bone<0 || bone>=bones ||
           coverage.size()!=model.meshVertices(mesh) || coverage.size()*bones>16000000) return 0;
        float target[coverage.size()*bones];
        for(0 => int i; i<coverage.size(); i++) 1.0 => target[i*bones+bone];
        return blend(model,mesh,target,coverage);
    }

    fun static int feather(Model3D model, int mesh, float strength) {
        if(model==null || !(strength>=0.0 && strength<=1.0)) return 0;
        model.meshVertices(mesh) => int vertices;
        model.bones(mesh) => int bones;
        if(vertices<1 || vertices>1000000 || bones<1 || bones>64 || vertices*bones>16000000) return 0;
        float weights[vertices*bones];
        if(!model.exportWeights(mesh,weights)) return 0;
        float channel[vertices];
        for(0 => int bone; bone<bones; bone++) {
            for(0 => int i; i<vertices; i++) weights[i*bones+bone] => channel[i];
            if(!ModelSculptMask.feather(model,mesh,channel,strength)) return 0;
            for(0 => int i; i<vertices; i++) channel[i] => weights[i*bones+bone];
        }
        limitInfluences(weights,vertices,bones);
        return model.setSkinWeights(mesh,weights);
    }

    fun static int transfer(Model3D destination, int mesh, Model3D source, int sourceMesh,
                            int correspondence[]) {
        if(destination==null || source==null || correspondence==null) return 0;
        destination.meshVertices(mesh) => int vertices;
        source.meshVertices(sourceMesh) => int sourceVertices;
        destination.bones(mesh) => int bones;
        if(vertices<1 || sourceVertices<1 || bones<1 || bones>64 ||
           bones!=source.bones(sourceMesh) || correspondence.size()!=vertices ||
           vertices*bones>16000000 || sourceVertices*bones>16000000) return 0;
        float sourceWeights[sourceVertices*bones], target[vertices*bones];
        if(!source.exportWeights(sourceMesh,sourceWeights)) return 0;
        for(0 => int i; i<vertices; i++) {
            correspondence[i] => int from;
            if(from<0 || from>=sourceVertices) return 0;
            for(0 => int j; j<bones; j++) sourceWeights[from*bones+j] => target[i*bones+j];
        }
        limitInfluences(target,vertices,bones);
        return destination.setSkinWeights(mesh,target);
    }
}
