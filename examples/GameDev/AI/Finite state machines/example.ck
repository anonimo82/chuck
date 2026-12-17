0 => int patrol;
1 => int pursue;
2 => int retreat;
patrol => int state;
[8,3,2,7,9] @=> int ranges[];
[10,10,2,2,8] @=> int health[];
for (int tick; tick < ranges.size(); tick++) {
    if (health[tick] <= 2) retreat => state;
    else if (ranges[tick] <= 3) pursue => state;
    else if (ranges[tick] >= 7 || state == retreat) patrol => state;
    if (state == patrol) <<< tick, "patrol" >>>;
    else if (state == pursue) <<< tick, "pursue" >>>;
    else <<< tick, "retreat" >>>;
    50::ms => now;
}
