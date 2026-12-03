// Inserisci il punteggio soltanto se entra in classifica. Sposta le voci dal fondo per evitare di sovrascriverle durante lo spostamento.

[90,70,30] @=> int record[];
80 => int punti;
for (0 => int i; i < record.size(); i++) {
    if (punti > record[i]) {
        for (record.size()-1 => int j; j > i; j--) record[j-1] => record[j];
        punti => record[i];
        break;
    }
}
for (0 => int i; i < record.size(); i++) <<< i+1,record[i] >>>;
