// FABRIK for a two-link arm in space.
[@(0.,0.,0.),@(1.,0.,0.),@(2.,0.,0.)] @=> vec3 joint[];
@(0.8,0.9,0.7) => vec3 target;
fun vec3 unit(vec3 value) {
    if (value.magnitude() < 0.00001) return @(1.,0.,0.);
    return value / value.magnitude();
}
for (int iteration; iteration < 16; iteration++) {
    target => joint[2];
    for (1 => int i; i >= 0; i--) joint[i+1] + unit(joint[i]-joint[i+1]) => joint[i];
    @(0.,0.,0.) => joint[0];
    for (1 => int i; i < joint.size(); i++) joint[i-1] + unit(joint[i]-joint[i-1]) => joint[i];
}
<<< "Elbow:", joint[1], "tip:", joint[2], "error:", (joint[2]-target).magnitude() >>>;
