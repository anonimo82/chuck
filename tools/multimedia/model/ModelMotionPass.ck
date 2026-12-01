@import "ChuGL";
@import "./ModelSceneCollection.ck";

public class ModelMotionPass {
    // previousMvp is the previous frame's row-major local-to-clip matrix.
    // Output RG is current minus previous UV, with Y increasing downward.
    fun static GGen build(GMesh mesh, float previousMvp[]) {
        return create(mesh,previousMvp,null);
    }

    // Positions are packed XYZ in the mesh's current vertex order.
    fun static GGen buildDeformed(GMesh mesh, float previousMvp[], float previousPositions[]) {
        if(previousPositions==null) return null;
        return create(mesh,previousMvp,previousPositions);
    }

    fun static GGen create(GMesh mesh, float previousMvp[], float previousPositions[]) {
        if(mesh==null || mesh.geometry()==null || mesh.material()==null ||
           previousMvp==null || previousMvp.size()!=16) return null;
        for(auto value : previousMvp)
            if(!(Math.fabs(value)<=1e9)) return null;

        "let previous_local = local;" => string previousVertex;
        "" => string previousBinding;
        if(previousPositions!=null) {
            previousPositions.size() => int count;
            mesh.geometry().vertexAttributeData(0) @=> float current[];
            mesh.geometry().vertexAttributeNumComponents() @=> int widths[];
            if(current==null || widths.size()<1 || widths[0]!=3 || count<9 ||
               count%3 || count>3000000 || current.size()!=count) return null;
            for(auto value : previousPositions)
                if(!(Math.fabs(value)<=1e9)) return null;
            "@group(1) @binding(3) var<storage, read> previous_positions: array<f32>;" => previousBinding;
            "let offset = vertex_index * 3u;
             let previous_local = vec4f(previous_positions[offset], previous_positions[offset+1u],
                                        previous_positions[offset+2u], 1.0);" => previousVertex;
        }

        ShaderDesc desc;
        "
        #include FRAME_UNIFORMS
        #include DRAW_UNIFORMS
        #include STANDARD_VERTEX_INPUT

        @group(1) @binding(0) var<uniform> row0: vec4f;
        @group(1) @binding(1) var<uniform> row1: vec4f;
        @group(1) @binding(2) var<uniform> row3: vec4f;
        " + previousBinding + "

        struct MotionVertex {
            @builtin(position) position: vec4f,
            @location(0) current: vec3f,
            @location(1) previous: vec3f,
        };
        @vertex fn vs_main(vertex: VertexInput, @builtin(vertex_index) vertex_index: u32) -> MotionVertex {
            let local = vec4f(vertex.position, 1.0);
            " + previousVertex + "
            let world = u_draw_instances[vertex.instance].model * local;
            let clip = u_frame.projection * u_frame.view * world;
            return MotionVertex(clip, clip.xyw, vec3f(dot(row0, previous_local),
                                                     dot(row1, previous_local),
                                                     dot(row3, previous_local)));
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
        if(previousPositions!=null) material.storageBuffer(3,previousPositions);
        material.cullMode(mesh.material().cullMode());
        material.topology(mesh.material().topology());
        return ModelSceneCollection.instantiateSelection([mesh],[material]);
    }
}
