// Keep the preview cursor separate from the chosen avatar. Confirm the selection before loading the starting stats.

["Vela", "Selce", "Malva"] @=> string names[];
[6, 4, 5] @=> int speed[];
0 => int cursor;
[1, 1, -1] @=> int motions[];
for (0 => int i; i < motions.size(); i++) {
    (cursor + motions[i] + names.size()) % names.size() => cursor;
    <<< "preview", names[cursor] >>>;
}
<<< "confirmed", names[cursor], speed[cursor] >>>;
