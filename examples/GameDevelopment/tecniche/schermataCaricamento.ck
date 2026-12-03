// Dividi la generazione delle risorse in blocchi e cedi tempo tra un blocco e l'altro. Avvia il livello soltanto quando il lavoro è completo.

float tabella[128];
16 => int blocco;
for (0 => int inizio; inizio < tabella.size(); blocco +=> inizio) {
    for (inizio => int i; i < inizio+blocco; i++) Math.sin(i*2*pi/tabella.size()) => tabella[i];
    <<< "caricamento",100*(inizio+blocco)/tabella.size() >>>;
    16::ms => now;
}
<<< "livello pronto",tabella[32] >>>;
