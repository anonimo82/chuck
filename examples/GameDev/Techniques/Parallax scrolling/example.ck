[0.15,0.45,1.0] @=> float ratio[];
[13,9,7] @=> int repeatWidth[];
for (int cameraX; cameraX <= 24; 4 +=> cameraX) {
    <<< "Camera:", cameraX >>>;
    for (int i; i < ratio.size(); i++) {
        Math.floor(cameraX * ratio[i]) $ int => int pixels;
        ((pixels % repeatWidth[i]) + repeatWidth[i]) % repeatWidth[i] => int offset;
        <<< "Layer", i, "draw origins", -offset, repeatWidth[i]-offset >>>;
    }
}
