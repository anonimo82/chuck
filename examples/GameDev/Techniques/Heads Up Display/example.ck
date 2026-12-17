fun string bar(int value, int maximum) {
    Math.max(0, Math.min(10, value*10/maximum)) => int filled;
    "" => string out;
    for (int i; i < 10; i++) (i < filled ? "#" : "-") +=> out;
    return out;
}
[100,70,30,0] @=> int damageState[];
for (int tick; tick < damageState.size(); tick++) {
    chout <= "Health [" <= bar(damageState[tick],100) <= "] Score " <= tick*250 <= IO.newline();
    50::ms => now;
}
