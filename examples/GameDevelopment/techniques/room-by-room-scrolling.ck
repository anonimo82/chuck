// Divide the world into rooms of equal width. Compute the camera and local position from the room coordinates.

[2,7,8,15,16,14] @=> int passi[];
8 => int larghezza;
-1 => int stanza;
for (0 => int i; i < passi.size(); i++) {
    passi[i] / larghezza => int nuova;
    if (nuova != stanza) <<< "load room", nuova >>>;
    nuova => stanza;
    <<< "camera and local x", stanza*larghezza, passi[i]%larghezza >>>;
}
