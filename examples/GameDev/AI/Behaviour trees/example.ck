fun int sequenceAttack(int seesEnemy, int inRange) {
    if (!seesEnemy) return 0;
    if (!inRange) return 0;
    <<< "attack" >>>;
    return 1;
}
fun int tick(int lowHealth, int seesEnemy, int inRange) {
    if (lowHealth) { <<< "heal" >>>; return 1; }
    if (sequenceAttack(seesEnemy, inRange)) return 1;
    <<< "patrol" >>>;
    return 1;
}
tick(0,0,0);
tick(0,1,0);
tick(0,1,1);
tick(1,1,1);
