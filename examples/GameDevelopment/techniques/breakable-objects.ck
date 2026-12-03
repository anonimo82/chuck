// Compare impact energy with the material threshold. When it breaks, remove the collider and spawn fragments at the impact point.

[2.0,5.0] @=> float velocita[];
1 => int intero;
for (0 => int i; i < velocita.size(); i++) {
    0.5*velocita[i]*velocita[i] => float energia;
    if (intero && energia >= 8.0) {
        0 => intero;
        for (0 => int pezzo; pezzo < 5; pezzo++) <<< "fragment vx and vy",pezzo-2,3+pezzo%2 >>>;
    }
    <<< "glass intact",intero >>>;
}
