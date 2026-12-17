// Alternate between the player's action and the enemy's response. Potions are limited. Use a to attack and p to heal.

"aapaa" => string moves;
if (me.args()) me.arg(0) => moves;
12 => int hero;
14 => int watcher;
1 => int potions;
for (0 => int i; i < moves.length() && hero > 0 && watcher > 0; i++) {
    if (moves.charAt(i)==112 && potions) {
        Math.min(12,hero+6) $ int => hero;
        potions--;
    }
    if (moves.charAt(i)==97) 4 -=> watcher;
    if (watcher > 0) 3 -=> hero;
    <<< "hero, guardian, potions",Math.max(0,hero) $ int,Math.max(0,watcher) $ int,potions >>>;
}
if (watcher <= 0) <<< "mission complete, +10 experience" >>>;
