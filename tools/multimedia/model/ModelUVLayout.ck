@import "ModelIO";

public class ModelUVLayout {
    fun static int unwrap(Model3D destination, Model3D source, int mesh, int seams[],
                          float sharpAngle, int projection, float frame[], float padding) {
        if(destination==null || source==null || seams==null ||
           !(sharpAngle==-1.0 || (sharpAngle>=0.0 && sharpAngle<=pi))) return 0;
        Model3D candidate;
        if(!candidate.uvSeamsFrom(source,mesh,seams)) return 0;
        if(sharpAngle>=0.0 && !candidate.edgeSplitFrom(candidate,0,sharpAngle)) return 0;
        if(!project(candidate,0,projection,frame) || !pack(candidate,0,padding)) return 0;
        return destination.copyFrom(candidate);
    }

    // Optional row-major 3x4 affine matrix selects a different coordinate frame.
    fun static int project(Model3D model, int mesh, int kind, float frame[]) {
        if(model==null || frame==null || kind<0 || kind>3 ||
           (frame.size()!=0 && frame.size()!=12)) return 0;
        model.meshVertices(mesh) => int count;
        if(count<1 || count>1000000) return 0;
        float xyz[3*count], uv[2*count];
        if(frame.size()) {
            if(!model.exportTransformedVertices(mesh,frame,xyz)) return 0;
        } else if(!model.exportVertices(mesh,xyz)) return 0;
        for(0 => int i; i<count; i++) {
            xyz[3*i] => float x;
            xyz[3*i+1] => float y;
            xyz[3*i+2] => float z;
            x => float u;
            y => float v;
            if(kind==1 || kind==2) {
                0.5+Math.atan2(y,x)/(2.0*pi) => u;
                z => v;
                if(kind==2) 0.5+Math.atan2(z,Math.sqrt(x*x+y*y))/pi => v;
            } else if(kind==3) {
                Math.fabs(x) => float ax;
                Math.fabs(y) => float ay;
                Math.fabs(z) => float az;
                int face;
                if(ax>=ay && ax>=az && ax>0.0) {
                    if(x>=0.0) { 0 => face; -z/ax => u; }
                    else { 1 => face; z/ax => u; }
                    y/ax => v;
                } else if(ay>=az && ay>0.0) {
                    if(y>=0.0) { 2 => face; -z/ay => v; }
                    else { 3 => face; z/ay => v; }
                    x/ay => u;
                } else if(az>0.0) {
                    if(z>=0.0) { 4 => face; x/az => u; }
                    else { 5 => face; -x/az => u; }
                    y/az => v;
                } else {
                    4 => face;
                    0.0 => u => v;
                }
                ((face%3)+0.5+0.5*u)/3.0 => u;
                ((face/3)+0.5+0.5*v)/2.0 => v;
            }
            u => uv[2*i];
            v => uv[2*i+1];
        }
        return model.setUV(mesh,uv);
    }

    fun static int root(int parents[], int item) {
        while(item!=parents[item]) {
            parents[parents[item]] => parents[item];
            parents[item] => item;
        }
        return item;
    }

    // Pack indexed connected components into padded atlas cells.
    fun static int pack(Model3D model, int mesh, float padding) {
        if(model==null || !(padding>=0.0 && padding<0.5)) return 0;
        model.meshVertices(mesh) => int count;
        model.edges(mesh) => int edges;
        if(count<1 || count>1000000 || edges<1 || edges>1500000) return 0;
        float uv[2*count];
        int pairs[2*edges], parents[count];
        if(!model.exportUV(mesh,uv) || !model.exportEdges(mesh,pairs)) return 0;
        for(0 => int i; i<count; i++) i => parents[i];
        for(0 => int i; i<pairs.size(); 2 +=> i)
            root(parents,pairs[i+1]) => parents[root(parents,pairs[i])];
        int slots[count];
        float lowU[count], lowV[count], highU[count], highV[count];
        0 => int islands;
        for(0 => int i; i<count; i++) {
            root(parents,i) => int component;
            uv[2*i] => float u;
            uv[2*i+1] => float v;
            if(!slots[component]) {
                ++islands => slots[component];
                u => lowU[component] => highU[component];
                v => lowV[component] => highV[component];
            } else {
                Math.min(lowU[component],u) => lowU[component];
                Math.min(lowV[component],v) => lowV[component];
                Math.max(highU[component],u) => highU[component];
                Math.max(highV[component],v) => highV[component];
            }
        }
        Math.ceil(Math.sqrt(islands)) $ int => int columns;
        (islands+columns-1)/columns => int rows;
        for(0 => int i; i<count; i++) {
            root(parents,i) => int component;
            slots[component]-1 => int slot;
            Math.max(highU[component]-lowU[component],highV[component]-lowV[component]) => float span;
            0.0 => float u => float v;
            if(span>0) {
                (uv[2*i]-lowU[component])/span => u;
                (uv[2*i+1]-lowV[component])/span => v;
            }
            (slot%columns+padding+u*(1-2*padding))/columns => uv[2*i];
            (slot/columns+padding+v*(1-2*padding))/rows => uv[2*i+1];
        }
        return model.setUV(mesh,uv);
    }
}
