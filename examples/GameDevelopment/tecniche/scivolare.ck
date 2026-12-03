// Applica la stessa spinta iniziale su due superfici. Dopo il rilascio moltiplica la velocità per un coefficiente di ritenzione.

[0.45,0.94] @=> float ritenzione[];
for (0 => int terreno; terreno < ritenzione.size(); terreno++) {
    4.0 => float v;
    0.0 => float x;
    for (0 => int i; i < 12; i++) {
        v * 0.1 +=> x;
        v*ritenzione[terreno] => v;
    }
    <<< "superficie e distanza",terreno,x >>>;
}
