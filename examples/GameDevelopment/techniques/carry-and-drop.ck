// While carrying the object, derive its position from the character's attachment point. Return it to the physics simulation on release.

2.0 => float y;
0.0 => float velocita;
for (0 => int i; i < 8; i++) {
    if (i < 4) 2.5 + 0.1*i => y;
    else {
        0.98 -=> velocita;
        Math.max(0, y + 0.1*velocita) => y;
    }
    <<< "being carried", i < 4, "height", y >>>;
}
