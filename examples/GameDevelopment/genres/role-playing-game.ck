// Alternate between the player's action and the enemy's response. Potions are limited. Use a to attack and p to heal.

"aapaa" => string mosse;
if (me.args()) me.arg(0) => mosse;
12 => int eroe;
14 => int guardiano;
1 => int pozioni;
for (0 => int i; i < mosse.length() && eroe > 0 && guardiano > 0; i++) {
    if (mosse.charAt(i)==112 && pozioni) {
        Math.min(12,eroe+6) $ int => eroe;
        pozioni--;
    }
    if (mosse.charAt(i)==97) 4 -=> guardiano;
    if (guardiano > 0) 3 -=> eroe;
    <<< "hero, guardian, potions",Math.max(0,eroe) $ int,Math.max(0,guardiano) $ int,pozioni >>>;
}
if (guardiano <= 0) <<< "mission complete, +10 experience" >>>;
