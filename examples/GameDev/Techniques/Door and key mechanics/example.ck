// Consume the key only when the player interacts near the door. Remember that it is open for subsequent interactions.

0 => int chiavi;
0 => int aperta;
for (0 => int i; i < 4; i++) {
    if (i == 1) chiavi++;
    else if (i != 0 && !aperta && chiavi > 0) {
        chiavi--;
        1 => aperta;
    }
    <<< "door and inventory",aperta,chiavi >>>;
}
