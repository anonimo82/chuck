// Replace the level state between updates. Initialize the starting position and objects from the new map.

[1, 4] @=> int inputs[];
[6, 9] @=> int exits[];
0 => int level;
inputs[level] => int x;
while (level < exits.size()) {
    if (x == exits[level]) {
        level++;
        if (level == exits.size()) break;
        inputs[level] => x;
        <<< "new level and entrance", level, x >>>;
    } else x++;
}
<<< "game over" >>>;
