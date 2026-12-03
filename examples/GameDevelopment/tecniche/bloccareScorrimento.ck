// Hold the camera at the gate until all objectives are complete. Clamp the camera position while leaving the character free to move.

[0, 0, 1, 2, 2] @=> int completati[];
for (0 => int frame; frame < completati.size(); frame++) {
    2 * frame => int richiesta;
    if (completati[frame] < 2 && richiesta > 3) 3 => richiesta;
    <<< "camera", richiesta, "objectives", completati[frame] >>>;
}
