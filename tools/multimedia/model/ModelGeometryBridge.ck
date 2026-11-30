@import "ModelIO";
@import "ChuGL";

// One mesh-local view. Rebind after replacing the scene or editing topology.
public class ModelGeometryBridge {
    Model3D @ source;
    Geometry geometry;
    int meshIndex;
    int vertexCount;
    int faceCount;
    int triangleCount;
    int ready;
    int skinned;
    float positions[0];
    float normals[0];
    int triangles[0];
    float uv[0];

    // Convert the full CPU triangle-list buffers into an editable snapshot.
    fun static int copyTrianglesToModel(Geometry input, Model3D destination) {
        if(input==null || destination==null) return 0;
        input.vertexAttributeNumComponents() @=> int widths[];
        input.vertexAttributeData(0) @=> float xyz[];
        input.vertexAttributeData(2) @=> float tex[];
        input.indices() @=> int indices[];
        if(widths.size()<3 || widths[0]!=3 || xyz.size()<9 ||
           xyz.size()>3000000 || xyz.size()%3!=0) return 0;
        xyz.size()/3 => int vertices;
        if(tex.size()>0 && (widths[2]!=2 || tex.size()!=vertices*2)) return 0;
        if(indices.size()==0) {
            if(vertices%3!=0) return 0;
            indices.size(vertices);
            for(0 => int i; i<vertices; i++) i => indices[i];
        }

        Model3D candidate;
        if(!candidate.createMesh(xyz,indices) || !candidate.computeNormals(0)) return 0;
        if(tex.size()>0 && !candidate.setUV(0,tex)) return 0;
        return destination.copyFrom(candidate);
    }

    fun int bind(Model3D model, int index) {
        0 => ready;
        if(model == null) return 0;
        model.meshVertices(index) => int nv;
        model.faces(index) => int nf;
        model.triangulatedFaces(index) => int nt;
        if(nv <= 0 || nf <= 0 || nt <= 0 || nv > 1000000 || nt > 1000000) return 0;
        model.bones(index) => int nb;
        if(nb < 0) return 0;
        float xyz[nv*3];
        float nrm[nv*3];
        int ids[nt*3];
        float tex[nv*2];
        if(!model.exportTriangulatedIndices(index, ids, nb==0)) return 0;
        if(nb > 0) {
            if(!model.exportPosedGeometry(index, xyz, nrm)) return 0;
        } else {
            if(!model.exportVertices(index, xyz)) return 0;
            if(!model.exportNormals(index, nrm) &&
               (nf==nt || !model.exportComputedNormals(index,nrm,1))) return 0;
        }
        // Missing UVs are represented by zero coordinates.
        model.exportUV(index, tex);
        model @=> source;
        index => meshIndex;
        nv => vertexCount;
        nf => faceCount;
        nt => triangleCount;
        nb > 0 => skinned;
        xyz @=> positions;
        nrm @=> normals;
        ids @=> triangles;
        tex @=> uv;
        geometry.vertexAttribute(0, 3, positions);
        geometry.vertexAttribute(1, 3, normals);
        geometry.vertexAttribute(2, 2, uv);
        geometry.indices(triangles);
        1 => ready;
        return 1;
    }

    fun int refresh() {
        if(!ready || source == null) return 0;
        if(source.meshVertices(meshIndex) != vertexCount ||
           source.faces(meshIndex) != faceCount ||
           source.triangulatedFaces(meshIndex) != triangleCount ||
           (source.bones(meshIndex) > 0) != skinned) return 0;
        if(skinned) {
            if(!source.exportPosedGeometry(meshIndex, positions, normals)) return 0;
        } else {
            if(faceCount!=triangleCount &&
               !source.exportTriangulatedIndices(meshIndex,triangles,1)) return 0;
            if(!source.exportVertices(meshIndex, positions)) return 0;
            if(!source.exportNormals(meshIndex, normals) &&
               (faceCount==triangleCount || !source.exportComputedNormals(meshIndex,normals,1))) return 0;
            if(faceCount!=triangleCount) geometry.indices(triangles);
        }
        // Publish only after the exports succeed. UVs are static.
        geometry.vertexAttribute(0, 3, positions);
        geometry.vertexAttribute(1, 3, normals);
        return 1;
    }
}
