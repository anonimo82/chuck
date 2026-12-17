// A square at Z=2 casts a pyramidal shadow away from the origin.
[@(0.4,0.2,4.0), @(2.2,1.6,4.0), @(0.2,0.2,1.0)] @=> vec3 samples[];
for (auto p : samples) {
    p.z * 0.25 => float edge;
    p.z >= 2.0 && Math.fabs(p.x) <= edge && Math.fabs(p.y) <= edge => int shadow;
    <<< "Sample", p, "in shadow volume:", shadow >>>;
}
