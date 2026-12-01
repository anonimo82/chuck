@import "ChuGL";
@import "./ModelSceneCollection.ck";

public class ModelTransmissionView {
    // Background is the linear color target of an earlier opaque scene pass.
    // Thickness is measured in world units along the slab's normal.
    fun static GGen build(GMesh mesh, Texture background, float ior,
                          float transmission, float thickness, vec3 tint) {
        return create(mesh,background,Texture.whitePixel(),ior,transmission,
                      thickness,tint,@(0.0,0.0,0.0),0);
    }

    fun static GGen buildVolume(GMesh mesh, Texture background, Texture thicknessMap,
                                float ior, float transmission, float thickness,
                                vec3 tint, vec3 absorption) {
        return create(mesh,background,thicknessMap,ior,transmission,thickness,
                      tint,absorption,1);
    }

    fun static GGen create(GMesh mesh, Texture background, Texture thicknessMap,
                           float ior, float transmission, float thickness,
                           vec3 tint, vec3 absorption, int volume) {
        if(mesh==null || mesh.geometry()==null || mesh.material()==null || background==null ||
           thicknessMap==null || (volume!=0 && volume!=1) ||
           !(ior>=1.0 && ior<=10.0 && transmission>=0.0 && transmission<=1.0 &&
             thickness>=0.0 && thickness<=1e6) ||
           !(tint.x>=0.0 && tint.x<=1.0 && tint.y>=0.0 && tint.y<=1.0 &&
             tint.z>=0.0 && tint.z<=1.0) ||
           !(absorption.x>=0.0 && absorption.x<=1e6 &&
             absorption.y>=0.0 && absorption.y<=1e6 &&
             absorption.z>=0.0 && absorption.z<=1e6)) return null;

        ShaderDesc desc;
        if(volume) 1 => desc.usesEnvMap;
        "" => string environmentInclude;
        "return tint;" => string environmentSample;
        if(volume) {
            "#include ENVIRONMENT_MAP_UNIFORMS\n" => environmentInclude;
            "return textureSampleLevel(u_envmap, linear_sampler, ray, 0.0).rgb;" => environmentSample;
        }
        "
        #include FRAME_UNIFORMS
        #include DRAW_UNIFORMS
        #include STANDARD_VERTEX_INPUT
        #include STANDARD_VERTEX_OUTPUT
        #include STANDARD_VERTEX_SHADER

        @group(1) @binding(0) var background: texture_2d<f32>;
        @group(1) @binding(1) var linear_sampler: sampler;
        " + environmentInclude + "
        @group(1) @binding(2) var<uniform> optics: vec4f;
        @group(1) @binding(3) var<uniform> tint: vec3f;
        @group(1) @binding(4) var thickness_map: texture_2d<f32>;
        @group(1) @binding(5) var<uniform> absorption: vec3f;

        fn sample_background(point: vec3f, ray: vec3f) -> vec3f {
            let clip = u_frame.projection * u_frame.view * vec4f(point, 1.0);
            let uv = (clip.xy / max(clip.w, 0.000001)) * vec2f(0.5, -0.5) + vec2f(0.5);
            if (optics.w == 0.0 || (clip.w > 0.0 && all(uv >= vec2f(0.0)) && all(uv <= vec2f(1.0)))) {
                return textureSampleLevel(background, linear_sampler, uv, 0.0).rgb;
            }
            " + environmentSample + "
        }

        @fragment fn fs_main(vertex: VertexOutput) -> @location(0) vec4f {
            let incident = normalize(vertex.v_worldpos - u_frame.camera_pos);
            var normal = normalize(vertex.v_normal);
            if (dot(normal, incident) > 0.0) { normal = -normal; }
            let ray = refract(incident, normal, 1.0 / optics.x);
            let thickness_scale = textureSampleLevel(thickness_map, linear_sampler, vertex.v_uv, 0.0).r;
            let path = optics.z * clamp(thickness_scale, 0.0, 1.0) / max(-dot(ray, normal), 0.0001);
            let exit_point = vertex.v_worldpos + ray * path;
            var exit_ray = incident;
            if (optics.w > 0.0) {
                exit_ray = refract(ray, normal, optics.x);
            }
            let refracted = sample_background(exit_point, exit_ray) * exp(-absorption * path);
            let cos_incidence = clamp(-dot(incident, normal), 0.0, 1.0);
            let ratio = (optics.x - 1.0) / (optics.x + 1.0);
            let f0 = ratio * ratio;
            let fresnel = f0 + (1.0 - f0) * pow(1.0 - cos_incidence, 5.0);
            let transmitted = optics.y * (1.0 - fresnel) * select(1.0, 1.0 - fresnel, optics.w > 0.0);
            return vec4f(mix(tint, refracted * tint, transmitted), 1.0);
        }
        " => desc.vertexCode => desc.fragmentCode;
        [VertexFormat.Float3,VertexFormat.Float3,VertexFormat.Float2] @=> desc.vertexLayout;
        Shader shader(desc);
        Material material;
        material.shader(shader);
        material.texture(0,background);
        material.sampler(1,TextureSampler.linear());
        material.uniformFloat4(2,@(ior,transmission,thickness,volume $ float));
        material.uniformFloat3(3,tint);
        material.texture(4,thicknessMap);
        material.uniformFloat3(5,absorption);
        material.cullMode(mesh.material().cullMode());
        material.topology(mesh.material().topology());
        return ModelSceneCollection.instantiateSelection([mesh],[material]);
    }
}
