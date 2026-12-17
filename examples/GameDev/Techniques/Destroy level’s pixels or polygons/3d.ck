// Generate two triangles for each surviving wall panel.
[@(-1.,0.,3.), @(0.,0.,3.), @(1.,0.,3.), @(2.,0.,3.)] @=> vec3 centers[];
@(0.2,0.,3.) => vec3 impact;
1.05 => float radius;
for (auto c : centers) {
    if ((c-impact).magnitude() <= radius) continue;
    c + @(-0.5,-0.5,0.) => vec3 a;
    c + @(0.5,-0.5,0.) => vec3 b;
    c + @(0.5,0.5,0.) => vec3 d;
    c + @(-0.5,0.5,0.) => vec3 e;
    <<< "Triangles", a,b,d, a,d,e >>>;
}
