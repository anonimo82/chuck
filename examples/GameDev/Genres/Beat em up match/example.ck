// Tick inputs: f forward, b back, j jab, k sweep, g standing guard, c crouching guard, . wait.
"ffjkjkjkjkjk" => string playerInput;
"..ggc.kg..c." => string rivalInput;
if (me.args() > 0) me.arg(0) => playerInput;
if (me.args() > 1) me.arg(1) => rivalInput;

fun int damage(int attack, int guard, int gap) {
    if (attack == 106 && gap <= 1 && guard != 103) return 2;
    if (attack == 107 && gap <= 2 && guard != 99) return 3;
    return 0;
}

[0,4] @=> int position[];
[10,10] @=> int health[];
[0,0] @=> int recovery[];
[0,0] @=> int rounds[];
for (1 => int roundId; roundId <= 3 && rounds[0] < 2 && rounds[1] < 2; roundId++) {
    0 => position[0] => recovery[0] => recovery[1];
    4 => position[1];
    10 => health[0] => health[1];
    for (int tick; tick < playerInput.length() && health[0] > 0 && health[1] > 0; tick++) {
        playerInput.charAt(tick) => int playerAction;
        46 => int rivalAction;
        if (rivalInput.length()) rivalInput.charAt(tick % rivalInput.length()) => rivalAction;
        if (recovery[0] > 0) { recovery[0]--; 46 => playerAction; }
        if (recovery[1] > 0) { recovery[1]--; 46 => rivalAction; }
        position[0] => int playerNext;
        position[1] => int rivalNext;
        if (playerAction == 102) playerNext++;
        if (playerAction == 98 && playerNext > 0) playerNext--;
        if (rivalAction == 102) rivalNext--;
        if (rivalAction == 98 && rivalNext < 6) rivalNext++;
        if (playerNext < rivalNext) { playerNext => position[0]; rivalNext => position[1]; }

        position[1] - position[0] => int gap;
        damage(playerAction,rivalAction,gap) => int toRival;
        damage(rivalAction,playerAction,gap) => int toPlayer;
        if (playerAction == 107) 1 => recovery[0];
        if (rivalAction == 107) 1 => recovery[1];
        Math.max(0,health[0]-toPlayer) => health[0];
        Math.max(0,health[1]-toRival) => health[1];
        <<< "Round", roundId, "tick", tick, "gap", gap, "damage", toPlayer, toRival, "health", health[0], health[1] >>>;
        50::ms => now;
    }
    if (health[0] > health[1]) rounds[0]++;
    if (health[1] > health[0]) rounds[1]++;
    <<< "Round wins", rounds[0], rounds[1] >>>;
}
<<< "Match", rounds[0], rounds[1] >>>;
