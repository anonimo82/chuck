// Consume the key only when the player interacts near the door. Remember that it is open for subsequent interactions.

0 => int keys;
0 => int isOpen;
for (0 => int i; i < 4; i++) {
    if (i == 1) keys++;
    else if (i != 0 && !isOpen && keys > 0) {
        keys--;
        1 => isOpen;
    }
    <<< "door and inventory",isOpen,keys >>>;
}
