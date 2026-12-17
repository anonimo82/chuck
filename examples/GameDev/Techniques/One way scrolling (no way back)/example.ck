// Remember the furthest the camera has moved. Keep the character from exiting behind the new left edge.

[2,5,8,7,3,11] @=> int richieste[];
0 => int camera;
for (0 => int i; i < richieste.size(); i++) {
    Math.max(camera, richieste[i]-2) $ int => camera;
    <<< "camera and player", camera, Math.max(camera, richieste[i]) $ int >>>;
}
