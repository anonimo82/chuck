// Hold the camera at the gate until all objectives are complete. Clamp the camera position while leaving the character free to move.

[0, 0, 1, 2, 2] @=> int completed[];
for (0 => int frame; frame < completed.size(); frame++) {
    2 * frame => int requested;
    if (completed[frame] < 2 && requested > 3) 3 => requested;
    <<< "camera", requested, "objectives", completed[frame] >>>;
}
