// Compare impact energy with the material threshold. When it breaks, remove the collider and spawn fragments at the impact point.

[2.0,5.0] @=> float speed[];
1 => int intact;
for (0 => int i; i < speed.size(); i++) {
    0.5*speed[i]*speed[i] => float energy;
    if (intact && energy >= 8.0) {
        0 => intact;
        for (0 => int piece; piece < 5; piece++) <<< "fragment vx and vy",piece-2,3+piece%2 >>>;
    }
    <<< "glass intact",intact >>>;
}
