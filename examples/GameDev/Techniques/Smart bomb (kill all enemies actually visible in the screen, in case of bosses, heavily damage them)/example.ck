// Damage every enemy that overlaps the viewport. For a boss, subtract a fixed amount of health.

[-2,3,9,13] @=> int positions[];
[30,30,200,40] @=> int health[];
for (0 => int i; i < health.size(); i++) {
    if (positions[i]+1 > 0 && positions[i]-1 < 10) {
        if (i == 2) Math.max(0, health[i]-70) $ int => health[i];
        else 0 => health[i];
    }
    <<< "enemy and health", i, health[i] >>>;
}
