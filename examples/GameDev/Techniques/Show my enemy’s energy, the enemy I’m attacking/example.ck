// Update the HUD with the target ID from the last hit. Clamp health at zero.

[60,90,35] @=> int health[];
[1,1,2] @=> int targets[];
for (0 => int i; i < targets.size(); i++) {
    targets[i] => int id;
    Math.max(0, health[id] - 25) $ int => health[id];
    <<< "enemy HUD", id, "health", health[id] >>>;
}
