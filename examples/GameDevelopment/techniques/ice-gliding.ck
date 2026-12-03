// Apply the same initial push on both surfaces. After release, multiply the speed by the surface's retention factor.

[0.45,0.94] @=> float ritenzione[];
for (0 => int terreno; terreno < ritenzione.size(); terreno++) {
    4.0 => float v;
    0.0 => float x;
    for (0 => int i; i < 12; i++) {
        v * 0.1 +=> x;
        v*ritenzione[terreno] => v;
    }
    <<< "surface and distance",terreno,x >>>;
}
