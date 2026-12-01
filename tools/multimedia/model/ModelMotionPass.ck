@import "ChuGL";
@import "./ModelSceneCollection.ck";

public class ModelMotionPass {
    // previousMvp is the previous frame's row-major local-to-clip matrix.
    // Output RG is current minus previous UV, with Y increasing downward.
    fun static GGen build(GMesh mesh, float previousMvp[]) {
        if(mesh==null || mesh.geometry()==null || mesh.material()==null ||
           previousMvp==null || previousMvp.size()!=16) return null;
        for(auto value : previousMvp)
            if(!(Math.fabs(value)<=1e9)) return null;

        ShaderDesc desc;
        "
        #include FRAME_UNIFORMS
        #include DRAW_UNIFORMS
        #include STANDARD_VERTEX_INPUT

        @group(1) @binding(0) var<uniform> row0: vec4f;
        @group(1) @binding(1) var<uniform> row1: vec4f;
        @group(1) @binding(2) var<uniform> row3: vec4f;

        struct MotionVertex {
            @builtin(position) position: vec4f,
            @location(0) current: vec3f,
            @location(1) previous: vec3f,
        };
        @vertex fn vs_main(vertex: VertexInput) -> MotionVertex {
            let local = vec4f(vertex.position, 1.0);
            let world = u_draw_instances[vertex.instance].model * local;
            let clip = u_frame.projection * u_frame.view * world;
            return MotionVertex(clip, clip.xyw, vec3f(dot(row0, local), dot(row1, local), dot(row3, local)));
        }
        @fragment fn fs_main(vertex: MotionVertex) -> @location(0) vec4f {
            if (vertex.previous.z <= 0.000001) {
                return vec4f(0.0);
            }
            let current = vertex.current.xy / vertex.current.z;
            let previous = vertex.previous.xy / vertex.previous.z;
            return vec4f((current - previous) * vec2f(0.5, -0.5), 0.0, 1.0);
        }
        " => desc.vertexCode => desc.fragmentCode;
        [VertexFormat.Float3,VertexFormat.Float3,VertexFormat.Float2] @=> desc.vertexLayout;
        Shader shader(desc);
        Material material;
        material.shader(shader);
        material.uniformFloat4(0,@(previousMvp[0],previousMvp[1],previousMvp[2],previousMvp[3]));
        material.uniformFloat4(1,@(previousMvp[4],previousMvp[5],previousMvp[6],previousMvp[7]));
        material.uniformFloat4(2,@(previousMvp[12],previousMvp[13],previousMvp[14],previousMvp[15]));
        material.cullMode(mesh.material().cullMode());
        material.topology(mesh.material().topology());
        return ModelSceneCollection.instantiateSelection([mesh],[material]);
    }
}
