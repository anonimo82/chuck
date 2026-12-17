// A pinhole camera at the origin looks along +Z.
fun float hit(vec3 direction, vec3 center, float radius) {
    direction.x*center.x + direction.y*center.y + direction.z*center.z => float along;
    center.x*center.x + center.y*center.y + center.z*center.z => float squared;
    along*along - squared + radius*radius => float discriminant;
    if (discriminant < 0.0) return -1.0;
    along - Math.sqrt(discriminant) => float entry;
    if (entry > 0) return entry;
    along + Math.sqrt(discriminant) => float leave;
    if (leave > 0) return leave;
    return -1.0;
}
[@(-2.,0.,6.), @(0.,0.,4.), @(3.,0.,9.), @(0.,0.,8.)] @=> vec3 center[];
[0.6,0.5,0.9,1.3] @=> float radius[];
[-0.3333,0.,0.3333] @=> float cursor[];
if (me.args() && me.arg(0) == "nokey") 0.8 => cursor[1];
0 => int key;
0 => int open;
for (auto x : cursor) {
    @(x,0.,1.) => vec3 ray;
    ray / ray.magnitude() => ray;
    -1 => int chosen;
    1e9 => float nearest;
    for (int i; i < center.size(); i++) {
        hit(ray,center[i],radius[i]) => float distance;
        if (distance > 0 && distance < nearest) {
            distance => nearest;
            i => chosen;
        }
    }
    <<< "Picked object:", chosen >>>;
    if (chosen == 0) <<< "The chalk mark points to the key." >>>;
    if (chosen == 1) 1 => key;
    if (chosen == 2) key => open;
}
<<< "Exit open:", open >>>;
