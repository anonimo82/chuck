fun vec3 relativeY(vec3 point, float angle) {
    return @(point.x*Math.cos(angle)+point.z*Math.sin(angle), point.y,
        point.z*Math.cos(angle)-point.x*Math.sin(angle));
}
[@(0.2,0.3,0.),@(0.9,0.3,0.),@(1.6,0.3,0.)] @=> vec3 rest[];
[0.0,0.5,1.0] @=> float childWeight[];
@(1.,0.,0.) => vec3 pivot;
for (int i; i < rest.size(); i++) {
    pivot + relativeY(rest[i] - pivot, 0.8) => vec3 child;
    rest[i] * (1.0-childWeight[i]) + child * childWeight[i] => vec3 posed;
    <<< "Vertex", i, "rest", rest[i], "posed", posed >>>;
}
