// Confronta l'energia dell'impatto con la soglia del materiale. Al superamento rimuovi il collider e genera frammenti dal punto d'urto.

[2.0,5.0] @=> float velocita[];
1 => int intero;
for (0 => int i; i < velocita.size(); i++) {
    0.5*velocita[i]*velocita[i] => float energia;
    if (intero && energia >= 8.0) {
        0 => intero;
        for (0 => int pezzo; pezzo < 5; pezzo++) <<< "frammento vx e vy",pezzo-2,3+pezzo%2 >>>;
    }
    <<< "vetro intero",intero >>>;
}
