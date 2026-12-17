// Check the crate's destination cell before moving either object. Keep both positions if the path is blocked.

1 => int player;
2 => int crate;
5 => int wall;
for (0 => int i; i < 5; i++) {
    player+1 => int forward;
    if (forward == crate && crate+1 != wall) {
        crate++;
        player++;
    }
    <<< "player and crate",player,crate >>>;
}
