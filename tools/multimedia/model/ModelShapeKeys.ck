@import "ModelIO";

public class ModelShapeKeys {
    fun static int compatible(Model3D base, int mesh, Model3D key, int keyMesh) {
        if(base==null || key==null) return 0;
        base.meshVertices(mesh) => int count;
        base.faces(mesh) => int faces;
        if(count<1 || count>1000000 || faces<1 || faces>1000000 ||
           count!=key.meshVertices(keyMesh) || faces!=key.faces(keyMesh)) return 0;
        for(0 => int face; face<faces; face++) {
            base.faceSize(mesh,face) => int width;
            if(width<3 || width!=key.faceSize(keyMesh,face)) return 0;
            for(0 => int i; i<width; i++)
                if(base.faceIndex(mesh,face,i)!=key.faceIndex(keyMesh,face,i)) return 0;
        }
        return 1;
    }

    fun static int relative(Model3D result, Model3D base, int mesh,
                            Model3D keys[], int keyMeshes[], float weights[]) {
        if(result==null || base==null || keys==null || keyMeshes==null || weights==null ||
           keys.size()<1 || keys.size()>64 || keys.size()!=weights.size() ||
           keys.size()!=keyMeshes.size()) return 0;
        base.meshVertices(mesh) => int count;
        if(count<1 || count*keys.size()>8000000) return 0;
        float rest[3*count], target[3*count];
        if(!base.exportVertices(mesh,rest)) return 0;
        vec3 offsets[count];
        for(0 => int key; key<keys.size(); key++) {
            if(!(Math.fabs(weights[key])<=1e9) || !compatible(base,mesh,keys[key],keyMeshes[key]) ||
               !keys[key].exportVertices(keyMeshes[key],target)) return 0;
            for(0 => int i; i<count; i++) {
                3*i => int j;
                @(target[j]-rest[j],target[j+1]-rest[j+1],target[j+2]-rest[j+2])*
                    weights[key] +=> offsets[i];
            }
        }
        return result.displaceFrom(base,mesh,offsets,1.0);
    }

    fun static int absolute(Model3D result, Model3D base, int mesh,
                            Model3D keys[], int keyMeshes[], float times[], float query) {
        if(keys==null || keyMeshes==null || times==null || keys.size()<1 || keys.size()>64 ||
           keys.size()!=keyMeshes.size() || keys.size()!=times.size() || !(Math.fabs(query)<=1e12)) return 0;
        for(0 => int i; i<times.size(); i++)
            if(!(Math.fabs(times[i])<=1e12) || (i>0 && times[i]<=times[i-1])) return 0;
        if(query<=times[0]) return relative(result,base,mesh,[keys[0]],[keyMeshes[0]],[1.0]);
        for(1 => int i; i<times.size(); i++) {
            if(query>=times[i]) continue;
            (query-times[i-1])/(times[i]-times[i-1]) => float fraction;
            return relative(result,base,mesh,[keys[i-1],keys[i]],[keyMeshes[i-1],keyMeshes[i]],
                            [1.0-fraction,fraction]);
        }
        times.size()-1 => int last;
        return relative(result,base,mesh,[keys[last]],[keyMeshes[last]],[1.0]);
    }
}
