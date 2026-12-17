// Divide the world into rooms of equal width. Compute the camera and local position from the room coordinates.

[2,7,8,15,16,14] @=> int steps[];
8 => int width;
-1 => int room;
for (0 => int i; i < steps.size(); i++) {
    steps[i] / width => int newValue;
    if (newValue != room) <<< "load room", newValue >>>;
    newValue => room;
    <<< "camera and local x", room*width, steps[i]%width >>>;
}
