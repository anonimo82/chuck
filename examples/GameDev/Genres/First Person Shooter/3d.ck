// First-person hitscan with one blocker and one target.
@(0.,1.5,0.) => vec3 eye;
@(0.,0.,1.) => vec3 aim;
[@(0.,1.5,8.), @(0.,1.5,4.)] @=> vec3 center[];
[0.65,0.45] @=> float radius[];
if (me.args() && me.arg(0) == "clear") 2.0 => center[1].x;
100.0 => float closest;
-1 => int hitId;
for (int i; i < center.size(); i++) {
    center[i] - eye => vec3 offset;
    offset.x*aim.x + offset.y*aim.y + offset.z*aim.z => float projection;
    radius[i]*radius[i] - ((offset.x*offset.x + offset.y*offset.y + offset.z*offset.z) - projection*projection) => float discriminant;
    if (discriminant < 0) continue;
    projection - Math.sqrt(discriminant) => float distance;
    if (distance > 0 && distance < closest) {
        i => hitId;
        distance => closest;
    }
}
100 => int health;
if (hitId == 0) 35 -=> health;
<<< "Impact index:", hitId, "target health:", health >>>;
