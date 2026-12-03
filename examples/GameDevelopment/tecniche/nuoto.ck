// Stima l'immersione, applica spinta proporzionale e smorza la velocità. Sotto la superficie permetti una bracciata su comando.

-0.8 => float y;
0.0 => float vy;
for (0 => int i; i < 12; i++) {
    Math.max(0,Math.min(1,-y)) => float immersione;
    if (i == 4 && immersione > 0) 1.0 +=> vy;
    (12*immersione-9.8)*0.1 +=> vy;
    vy*(1-0.2*immersione) => vy;
    0.1*vy +=> y;
    <<< "quota e immersione",y,immersione >>>;
}
