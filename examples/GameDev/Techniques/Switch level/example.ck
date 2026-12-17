// Replace the level state between updates. Initialize the starting position and objects from the new map.

[1, 4] @=> int ingressi[];
[6, 9] @=> int uscite[];
0 => int livello;
ingressi[livello] => int x;
while (livello < uscite.size()) {
    if (x == uscite[livello]) {
        livello++;
        if (livello == uscite.size()) break;
        ingressi[livello] => x;
        <<< "new level and entrance", livello, x >>>;
    } else x++;
}
<<< "game over" >>>;
