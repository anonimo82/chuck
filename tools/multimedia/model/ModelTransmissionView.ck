@import "ChuGL";
@import "./ModelSceneCollection.ck";

public class ModelTransmissionView {
    // Background is the linear color target of an earlier opaque scene pass.
    // Thickness is measured in world units along the slab's normal.
    fun static GGen build(GMesh mesh, Texture background, float ior,
                          float transmission, float thickness, vec3 tint) {
        if(mesh==null || mesh.geometry()==null || mesh.material()==null || background==null ||
           !(ior>=1.0 && ior<=10.0 && transmission>=0.0 && transmission<=1.0 &&
             thickness>=0.0 && thickness<=1e6) ||
           !(tint.x>=0.0 && tint.x<=1.0 && tint.y>=0.0 && tint.y<=1.0 &&
             tint.z>=0.0 && tint.z<=1.0)) return null;

        ShaderDesc desc;
        "
        #include FRAME_UNIFORMS
        #include DRAW_UNIFORMS
        #include STANDARD_VERTEX_INPUT
        #include STANDARD_VERTEX_OUTPUT
        #include STANDARD_VERTEX_SHADER

        @group(1) @binding(0) var background: texture_2d<f32>;
        @group(1) @binding(1) var linear_sampler: sampler;
        @group(1) @binding(2) var<uniform> optics: vec3f;
        @group(1) @binding(3) var<uniform> tint: vec3f;

        fn screen(point: vec3f) -> vec2f {
            let clip = u_frame.projection * u_frame.view * vec4f(point, 1.0);
            return (clip.xy / max(clip.w, 0.000001)) * vec2f(0.5, -0.5) + vec2f(0.5);
        }

        @fragment fn fs_main(vertex: VertexOutput) -> @location(0) vec4f {
            let incident = normalize(vertex.v_worldpos - u_frame.camera_pos);
            var normal = normalize(vertex.v_normal);
            if (dot(normal, incident) > 0.0) { normal = -normal; }
            let ray = refract(incident, normal, 1.0 / optics.x);
            let path = optics.z / max(-dot(ray, normal), 0.0001);
            let exit_point = vertex.v_worldpos + ray * path;
            let refracted = textureSampleLevel(background, linear_sampler,
                                               screen(exit_point), 0.0).rgb;
            let cos_incidence = clamp(-dot(incident, normal), 0.0, 1.0);
            let ratio = (optics.x - 1.0) / (optics.x + 1.0);
            let f0 = ratio * ratio;
            let fresnel = f0 + (1.0 - f0) * pow(1.0 - cos_incidence, 5.0);
            let transmitted = optics.y * (1.0 - fresnel);
            return vec4f(mix(tint, refracted * tint, transmitted), 1.0);
        }
        " => desc.vertexCode => desc.fragmentCode;
        [VertexFormat.Float3,VertexFormat.Float3,VertexFormat.Float2] @=> desc.vertexLayout;
        Shader shader(desc);
        Material material;
        material.shader(shader);
        material.texture(0,background);
        material.sampler(1,TextureSampler.linear());
        material.uniformFloat3(2,@(ior,transmission,thickness));
        material.uniformFloat3(3,tint);
        material.cullMode(mesh.material().cullMode());
        material.topology(mesh.material().topology());
        return ModelSceneCollection.instantiateSelection([mesh],[material]);
    }
}
