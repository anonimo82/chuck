@import "ChuGL";
@import "./ModelSceneCollection.ck";

public class ModelSurfacePass {
    // RGB stores the signed world-space normal, alpha stores positive view depth.
    // Clear the target to zero so uncovered pixels have zero depth.
    fun static GGen build(GMesh meshes[]) {
        if(meshes==null || meshes.size()<1 || meshes.size()>4096) return null;

        ShaderDesc desc;
        "
        #include FRAME_UNIFORMS
        #include DRAW_UNIFORMS
        #include STANDARD_VERTEX_INPUT
        #include STANDARD_VERTEX_OUTPUT
        #include STANDARD_VERTEX_SHADER

        @fragment fn fs_main(in: VertexOutput) -> @location(0) vec4f {
            let view_position = u_frame.view * vec4f(in.v_worldpos, 1.0);
            return vec4f(normalize(in.v_normal), -view_position.z);
        }
        " => desc.vertexCode => desc.fragmentCode;
        [VertexFormat.Float3,VertexFormat.Float3,VertexFormat.Float2] @=> desc.vertexLayout;
        Shader shader(desc);

        GGen @ selected[0];
        Material @ overrides[0];
        for(auto mesh : meshes) {
            if(mesh==null || mesh.geometry()==null || mesh.material()==null ||
               ModelSceneCollection.objectIndex(selected,mesh)>=0) return null;
            Material surface;
            surface.shader(shader);
            surface.cullMode(mesh.material().cullMode());
            surface.topology(mesh.material().topology());
            selected << mesh;
            overrides << surface;
        }
        return ModelSceneCollection.instantiateSelection(selected,overrides);
    }
}
