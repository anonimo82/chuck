// Remember the furthest the camera has moved. Keep the character from exiting behind the new left edge.

[2,5,8,7,3,11] @=> int requests[];
0 => int camera;
for (0 => int i; i < requests.size(); i++) {
    Math.max(camera, requests[i]-2) $ int => camera;
    <<< "camera and player", camera, Math.max(camera, requests[i]) $ int >>>;
}
