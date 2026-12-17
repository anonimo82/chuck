[@(0.,0.),@(1.,3.),@(3.,2.),@(4.,0.)] @=> vec2 control[];
for (int i; i <= 10; i++) {
    i/10.0 => float t;
    1.0-t => float u;
    control[0]*(u*u*u)+control[1]*(3*u*u*t)+control[2]*(3*u*t*t)+control[3]*(t*t*t) => vec2 point;
    <<< "Curve sample:", t, point >>>;
}
