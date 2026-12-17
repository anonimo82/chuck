// Pose a two-bone hierarchy from local angles.
fun vec3 yaw(vec3 p,float angle) {
    return @(p.x*Math.cos(angle)+p.z*Math.sin(angle),p.y,p.z*Math.cos(angle)-p.x*Math.sin(angle));
}
fun vec3 pitch(vec3 p,float angle) {
    return @(p.x,p.y*Math.cos(angle)-p.z*Math.sin(angle),p.y*Math.sin(angle)+p.z*Math.cos(angle));
}
@(0.,0.,1.4) => vec3 upper;
@(0.,0.,1.1) => vec3 lower;
for (int frame; frame <= 8; frame++) {
    frame/8.0 => float phase;
    phase * 1.2 => float shoulderAngle;
    Math.sin(phase*Math.PI) => float elbowAngle;
    yaw(upper,shoulderAngle) => vec3 elbow;
    elbow + yaw(pitch(lower,elbowAngle),shoulderAngle) => vec3 wrist;
    <<< frame, "elbow", elbow, "wrist", wrist >>>;
    33::ms => now;
}
