[@(0.,0.,0.),@(4.,0.,1.),@(7.,0.,3.)] @=> vec3 spawn[];
[1,0,1] @=> int enabled[];
@(4.,0.,2.) => vec3 danger;
-1 => int chosen;
-1.0 => float best;
for (int i; i < spawn.size(); i++) {
    if (!enabled[i]) continue;
    (spawn[i] - danger).magnitude() => float distance;
    if (distance > best) { distance => best; i => chosen; }
}
if (chosen >= 0) <<< "Spawn", chosen, spawn[chosen] >>>;
else <<< "No spawn point available." >>>;
