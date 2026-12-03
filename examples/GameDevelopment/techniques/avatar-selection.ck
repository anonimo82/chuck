// Keep the preview cursor separate from the chosen avatar. Confirm the selection before loading the starting stats.

["Vela", "Selce", "Malva"] @=> string nomi[];
[6, 4, 5] @=> int velocita[];
0 => int cursore;
[1, 1, -1] @=> int movimenti[];
for (0 => int i; i < movimenti.size(); i++) {
    (cursore + movimenti[i] + nomi.size()) % nomi.size() => cursore;
    <<< "preview", nomi[cursore] >>>;
}
<<< "confirmed", nomi[cursore], velocita[cursore] >>>;
