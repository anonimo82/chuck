// Update the HUD with the target ID from the last hit. Clamp health at zero.

[60,90,35] @=> int vita[];
[1,1,2] @=> int bersagli[];
for (0 => int i; i < bersagli.size(); i++) {
    bersagli[i] => int id;
    Math.max(0, vita[id] - 25) $ int => vita[id];
    <<< "enemy HUD", id, "health", vita[id] >>>;
}
