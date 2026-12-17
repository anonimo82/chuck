// All combatants have the same attack and defense. Only their type changes.
["Stone","Current","Grove"] @=> string names[];
12 => int attack;
4 => int defense;
30 => int startingHealth;
fun int damage(int attackType, int defenseType) {
    (attackType-defenseType+3)%3 => int difference;
    Math.max(0,attack-defense) => int baseDamage;
    if (difference == 1) return baseDamage * 3 / 2;
    if (difference == 2) return baseDamage / 2;
    return baseDamage;
}
for (int unit; unit < names.size(); unit++) {
    for (int opponent; opponent < names.size(); opponent++) {
        damage(unit,opponent) => int dealt;
        damage(opponent,unit) => int received;
        <<< names[unit], "vs", names[opponent], "damage dealt", dealt, "received", received,
            "health after exchange", startingHealth-received, startingHealth-dealt >>>;
    }
}
