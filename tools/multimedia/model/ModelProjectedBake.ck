@import "ChuGL";
@import "./ModelSceneCollection.ck";

public class ModelProjectedBake {
    // Source triangles are packed XYZ corners in destination-local space.
    // Mode 0 writes tangent normals. Mode 1 writes bounce RGB and visibility A.
    fun static GGen build(GMesh mesh, float triangles[], int mode, float distance, vec3 bounceRadiance) {
        if(mesh==null || mesh.geometry()==null || mesh.material()==null || triangles==null ||
           triangles.size()<9 || triangles.size()%9 || triangles.size()>9216 ||
           mode<0 || mode>1 || !(distance>=0.0001 && distance<=1e6) ||
           !(bounceRadiance.x>=0.0 && bounceRadiance.x<=1.0 &&
             bounceRadiance.y>=0.0 && bounceRadiance.y<=1.0 &&
             bounceRadiance.z>=0.0 && bounceRadiance.z<=1.0)) return null;
        for(auto coordinate : triangles)
            if(!(Math.fabs(coordinate)<=1e6)) return null;

        ShaderDesc desc;
        "
        #include FRAME_UNIFORMS
        #include DRAW_UNIFORMS
        #include STANDARD_VERTEX_INPUT
        @group(1) @binding(0) var<storage, read> source: array<f32>;
        @group(1) @binding(1) var<uniform> config: vec3f;
        @group(1) @binding(2) var<uniform> bounce: vec3f;

        struct Vertex {
            @builtin(position) clip: vec4f,
            @location(0) point: vec3f,
            @location(1) normal: vec3f,
            @location(2) uv: vec2f,
        };
        @vertex fn vs_main(vertex: VertexInput) -> Vertex {
            let homogeneous = u_draw_instances[vertex.instance].model[3].w;
            return Vertex(vec4f(vertex.uv * 2.0 - vec2f(1.0), 0.5, homogeneous),
                          vertex.position, vertex.normal, vertex.uv);
        }

        fn corner(index: u32) -> vec3f {
            return vec3f(source[index], source[index + 1u], source[index + 2u]);
        }

        // xyz is the nearest geometric normal, w is the distance or the upper bound.
        fn trace(origin: vec3f, direction: vec3f) -> vec4f {
            var nearest = vec4f(0.0, 0.0, 0.0, config.y);
            for (var i = 0u; i < u32(config.z) * 9u; i += 9u) {
                let a = corner(i);
                let ab = corner(i + 3u) - a;
                let ac = corner(i + 6u) - a;
                let p = cross(direction, ac);
                let determinant = dot(ab, p);
                if (abs(determinant) < 0.00000001) { continue; }
                let offset = origin - a;
                let u = dot(offset, p) / determinant;
                if (u < 0.0 || u > 1.0) { continue; }
                let q = cross(offset, ab);
                let v = dot(direction, q) / determinant;
                if (v < 0.0 || u + v > 1.0) { continue; }
                let distance = dot(ac, q) / determinant;
                if (distance > 0.000001 && distance < nearest.w) {
                    nearest = vec4f(normalize(cross(ab, ac)), distance);
                }
            }
            return nearest;
        }

        @fragment fn fs_main(vertex: Vertex) -> @location(0) vec4f {
            let dx = dpdx(vertex.point);
            let dy = dpdy(vertex.point);
            let du = dpdx(vertex.uv);
            let dv = dpdy(vertex.uv);
            let n = normalize(vertex.normal);
            let uv_det = du.x * dv.y - du.y * dv.x;
            if (u_frame.resolution.x < 1 || abs(uv_det) < 0.0000000001) { return vec4f(0.0); }
            let raw_tangent = (dx * dv.y - dy * du.y) / uv_det;
            let tangent = normalize(raw_tangent - n * dot(raw_tangent, n));
            let raw_bitangent = (dy * du.x - dx * dv.x) / uv_det;
            let perpendicular = cross(n, tangent);
            let bitangent = perpendicular * select(-1.0, 1.0, dot(perpendicular, raw_bitangent) >= 0.0);
            if (config.x == 0.0) {
                let front = trace(vertex.point - n * 0.00001, n);
                let back = trace(vertex.point + n * 0.00001, -n);
                let hit = select(back, front, front.w <= back.w);
                if (hit.w >= config.y) { return vec4f(0.5, 0.5, 1.0, 1.0); }
                let local = vec3f(dot(hit.xyz, tangent), dot(hit.xyz, bitangent), dot(hit.xyz, n));
                return vec4f(local * 0.5 + vec3f(0.5), 1.0);
            }

            var occluded = 0.0;
            var indirect = vec3f(0.0);
            for (var sample = 0u; sample < 8u; sample++) {
                let radial = sqrt((f32(sample) + 0.5) / 8.0);
                let azimuth = f32(sample) * 2.39996323;
                let ray = tangent * (radial * cos(azimuth)) +
                          bitangent * (radial * sin(azimuth)) + n * sqrt(1.0 - radial * radial);
                let hit = trace(vertex.point + n * 0.00001, ray);
                if (hit.w < config.y) {
                    occluded += 1.0;
                    indirect += bounce * max(dot(hit.xyz, -ray), 0.0);
                }
            }
            return vec4f(indirect * 0.125, 1.0 - occluded * 0.125);
        }
        " => desc.vertexCode => desc.fragmentCode;
        [VertexFormat.Float3,VertexFormat.Float3,VertexFormat.Float2] @=> desc.vertexLayout;
        Shader shader(desc);
        Material material;
        material.shader(shader);
        material.storageBuffer(0,triangles);
        material.uniformFloat3(1,@(mode $ float,distance,triangles.size()/9 $ float));
        material.uniformFloat3(2,bounceRadiance);
        material.cullMode(Material.Cull_None);
        material.blend(Material.BlendMode_Replace);
        return ModelSceneCollection.instantiateSelection([mesh],[material]);
    }
}
