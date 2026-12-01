@import "ChuGL";
@import "./ModelSceneCollection.ck";

public class ModelUVBake {
    // Modes 0–2 bake into UV space. Modes 3–7 render through the camera.
    fun static GGen view(GMesh mesh, int mode, Texture source, vec3 tint) {
        if(mesh==null || mesh.geometry()==null || mesh.material()==null ||
           mode<0 || mode>7 || (mode==2 && source==null) ||
           !ModelSceneCollection.validPlacement(tint)) return null;

        ShaderDesc desc;
        1 => desc.lit;
        "
        #include FRAME_UNIFORMS
        #include DRAW_UNIFORMS
        #include LIGHTING_UNIFORMS
        #include STANDARD_VERTEX_INPUT

        @group(1) @binding(0) var<uniform> mode: i32;
        @group(1) @binding(1) var source_texture: texture_2d<f32>;
        @group(1) @binding(2) var source_sampler: sampler;
        @group(1) @binding(3) var<uniform> tint: vec3f;

        struct BakeVertex {
            @builtin(position) clip: vec4f,
            @location(0) world: vec3f,
            @location(1) normal: vec3f,
            @location(2) uv: vec2f,
        };

        @vertex fn vs_main(vertex: VertexInput) -> BakeVertex {
            let draw = u_draw_instances[vertex.instance];
            let world = draw.model * vec4f(vertex.position, 1.0);
            var result: BakeVertex;
            result.clip = vec4f(vertex.uv * 2.0 - vec2f(1.0), 0.5, 1.0);
            if (mode >= 3) {
                result.clip = u_frame.projection * u_frame.view * world;
            }
            result.world = world.xyz;
            result.normal = (draw.normal * vec4f(vertex.normal, 0.0)).xyz;
            result.uv = vertex.uv;
            return result;
        }

        fn direct_light(world: vec3f, normal: vec3f, specular: bool) -> vec3f {
            var lighting = vec3f(0.0);
            for (var index = 0; index < u_frame.num_lights; index++) {
                let light = u_lights[index];
                var direction = -light.direction;
                var attenuation = 1.0;
                if (light.light_type == 2 || light.light_type == 3) {
                    direction = light.position - world;
                    let radius = max(light.point_and_spot_radius, 0.0001);
                    attenuation = pow(clamp(1.0 - dot(direction, direction) / (radius * radius),
                                            0.0, 1.0), light.point_and_spot_falloff);
                    if (light.light_type == 3) {
                        let angle = dot(-normalize(direction), normalize(light.direction));
                        attenuation *= smoothstep(light.spot_cos_angle_max,
                                                   light.spot_cos_angle_min, angle);
                    }
                } else if (light.light_type != 1) {
                    continue;
                }
                if (dot(direction, direction) > 0.0) {
                    let light_direction = normalize(direction);
                    let diffuse = max(dot(normal, light_direction), 0.0);
                    var weight = diffuse;
                    if (specular && diffuse > 0.0) {
                        let halfway = light_direction + normalize(u_frame.camera_pos - world);
                        weight = 0.0;
                        if (dot(halfway, halfway) > 0.0) {
                            weight = pow(max(dot(normal, normalize(halfway)), 0.0), 32.0);
                        }
                    }
                    lighting += light.color * attenuation * weight;
                }
            }
            return lighting;
        }

        @fragment fn fs_main(vertex: BakeVertex) -> @location(0) vec4f {
            let normal = normalize(vertex.normal);
            if (mode == 1) {
                return vec4f(normal * 0.5 + vec3f(0.5), 1.0);
            }
            if (mode == 2 || mode == 6) {
                let sampled = textureSampleLevel(source_texture, source_sampler, vertex.uv, 0.0);
                return vec4f(sampled.rgb * tint, sampled.a);
            }
            if (mode == 4) {
                return vec4f(u_frame.ambient_light * tint, 1.0);
            }
            if (mode == 5 || mode == 7) {
                return vec4f(direct_light(vertex.world, normal, mode == 7) * tint, 1.0);
            }
            let lighting = u_frame.ambient_light + direct_light(vertex.world, normal, false);
            if (mode == 3) {
                return vec4f(tint * floor(clamp(lighting, vec3f(0.0), vec3f(1.0)) * 4.0) * 0.25, 1.0);
            }
            return vec4f(lighting, 1.0);
        }
        " => desc.vertexCode => desc.fragmentCode;
        [VertexFormat.Float3,VertexFormat.Float3,VertexFormat.Float2] @=> desc.vertexLayout;
        Shader shader(desc);
        Material material;
        material.shader(shader);
        material.uniformInt(0,mode);
        if(source==null) Texture.whitePixel() @=> source;
        material.texture(1,source);
        material.sampler(2,TextureSampler.linear());
        material.uniformFloat3(3,tint);
        material.topology(mesh.material().topology());
        if(mode>=3) material.cullMode(mesh.material().cullMode());
        else material.cullMode(Material.Cull_None);
        return ModelSceneCollection.instantiateSelection([mesh],[material]);
    }
}
