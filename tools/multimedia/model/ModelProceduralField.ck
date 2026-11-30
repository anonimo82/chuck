@import "ModelIO";

// Override value and includes to define a scalar field and its active region.
public class ModelProceduralField {
    fun float value(vec3 position) { return 0.0; }
    fun int includes(vec3 position) { return 1; }

    // Inactive vertices sample to zero. Output is written after validation.
    fun int sample(Model3D source, int mesh, float output[]) {
        if(source==null || output==null) return 0;
        source.meshVertices(mesh) => int count;
        if(count<1 || count>1000000 || output.size()!=count) return 0;
        float positions[3*count];
        if(!source.exportVertices(mesh,positions)) return 0;
        float samples[count];
        for(0 => int i; i<count; i++) {
            @(positions[3*i],positions[3*i+1],positions[3*i+2]) => vec3 point;
            if(includes(point)) value(point) => samples[i];
            if(!(Math.fabs(samples[i])<=1e9)) return 0;
        }
        for(0 => int i; i<count; i++) samples[i] => output[i];
        return 1;
    }

    // One grouped operation: offset vertices and write a color ramp on a snapshot.
    fun int apply(Model3D source, int mesh, Model3D destination,
                  vec3 direction, vec4 lowColor, vec4 highColor) {
        if(source==null || destination==null) return 0;
        if(!(Math.fabs(direction.x)<=1e9 && Math.fabs(direction.y)<=1e9 &&
             Math.fabs(direction.z)<=1e9)) return 0;
        source.meshVertices(mesh) => int count;
        if(count<1 || count>1000000) return 0;
        float values[count];
        if(!sample(source,mesh,values)) return 0;
        vec3 offsets[count];
        float colors[4*count];
        for(0 => int i; i<count; i++) {
            values[i] => float scalar;
            direction*scalar => offsets[i];
            Math.max(0.0,Math.min(scalar,1.0)) => float blend;
            lowColor+(highColor-lowColor)*blend => vec4 color;
            color.x => colors[4*i];
            color.y => colors[4*i+1];
            color.z => colors[4*i+2];
            color.w => colors[4*i+3];
        }
        Model3D candidate;
        if(!candidate.displaceFrom(source,mesh,offsets,1.0) || !candidate.setColors(0,colors)) return 0;
        return destination.copyFrom(candidate);
    }
}
