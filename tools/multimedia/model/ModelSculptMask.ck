@import "ModelIO";

// Protection is vertex-major: 0 allows the full stroke, 1 protects the vertex.
public class ModelSculptMask {
    fun static int valid(float protection[]) {
        if(protection==null || protection.size()<1 || protection.size()>1000000) return 0;
        for(auto weight : protection)
            if(!(weight>=0.0 && weight<=1.0)) return 0;
        return 1;
    }

    fun static int invert(float protection[]) {
        if(!valid(protection)) return 0;
        for(0 => int i; i<protection.size(); i++) 1.0-protection[i] => protection[i];
        return 1;
    }

    fun static int fromFaces(Model3D source, int mesh, int faces[], float protection[]) {
        if(source==null || faces==null || protection==null) return 0;
        source.meshVertices(mesh) => int count;
        if(count<1 || count>1000000 || protection.size()!=count || faces.size()>source.faces(mesh))
            return 0;
        float next[count];
        for(auto face : faces) {
            source.faceSize(mesh,face) => int width;
            if(width<3 || width>4096) return 0;
            for(0 => int j; j<width; j++) {
                source.faceIndex(mesh,face,j) => int vertex;
                if(vertex<0 || vertex>=count) return 0;
                1.0 => next[vertex];
            }
        }
        for(0 => int i; i<count; i++) next[i] => protection[i];
        return 1;
    }

    fun static int feather(Model3D source, int mesh, float protection[], float strength) {
        if(source==null || !valid(protection) || !(strength>=0.0 && strength<=1.0)) return 0;
        source.meshVertices(mesh) => int count;
        source.edges(mesh) => int edges;
        if(count!=protection.size() || edges<1 || edges>1500000) return 0;
        int endpoints[2*edges];
        if(!source.exportEdges(mesh,endpoints)) return 0;
        float sums[count];
        int neighbors[count];
        for(0 => int i; i<endpoints.size(); 2 +=> i) {
            endpoints[i] => int a;
            endpoints[i+1] => int b;
            protection[b] +=> sums[a];
            protection[a] +=> sums[b];
            neighbors[a]++;
            neighbors[b]++;
        }
        for(0 => int i; i<count; i++)
            if(neighbors[i]) (sums[i]/neighbors[i]-protection[i])*strength +=> protection[i];
        return 1;
    }

    fun static int sculpt(Model3D destination, Model3D source, int mesh,
                          float protection[], int operation, vec3 center, float radius,
                          float strength, vec3 direction, int falloff) {
        if(destination==null || source==null || !valid(protection) ||
           protection.size()!=source.meshVertices(mesh)) return 0;
        Model3D stroke;
        if(!stroke.sculptFrom(source,mesh,operation,center,radius,strength,direction,falloff)) return 0;
        protection.size() => int count;
        float before[3*count], after[3*count];
        if(!source.exportVertices(mesh,before) || !stroke.exportVertices(0,after)) return 0;
        vec3 offsets[count];
        for(0 => int i; i<count; i++) {
            3*i => int j;
            @(after[j]-before[j],after[j+1]-before[j+1],after[j+2]-before[j+2])*
                 (1.0-protection[i]) => offsets[i];
        }
        return destination.displaceFrom(source,mesh,offsets,1.0);
    }
}
