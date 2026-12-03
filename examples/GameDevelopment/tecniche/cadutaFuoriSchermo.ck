// Congela la camera quando inizia la sequenza di morte. Integra l'impulso iniziale e la gravità finché il personaggio è fuori campo.

4.0 => float y;
3.0 => float vy;
8.0 => float camera;
while (y > -1) {
    0.98 -=> vy;
    vy * 0.1 +=> y;
    <<< "camera ferma e caduta", camera, y >>>;
    100::ms => now;
}
