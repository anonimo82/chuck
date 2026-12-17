// Enemies follow a fixed path. Press b to build a tower. Each tower targets the enemy furthest along the path within its range.

"b..b......." => string moves;
if (me.args()) me.arg(0) => moves;
[0,-2,-4] @=> int x[];
[2,2,2] @=> int health[];
[3,6] @=> int towers[];
2 => int credits;
0 => int activeFlags => int violations;
for (0 => int i; i < moves.length(); i++) {
    if (moves.charAt(i)==98 && activeFlags<towers.size() && credits>0) {
        activeFlags++;
        credits--;
    }
    for (0 => int n; n<x.size(); n++) if (health[n]>0) x[n]++;
    for (0 => int t; t<activeFlags; t++) {
        for (0 => int n; n<x.size(); n++) {
            if (health[n]>0 && Math.fabs(x[n]-towers[t])<=1) {
                health[n]--;
                if (!health[n]) credits++;
                break;
            }
        }
    }
    for (0 => int n; n<x.size(); n++) if (health[n]>0 && x[n]>=9) {
        0 => health[n];
        violations++;
    }
    <<< "credits and enemies at the base",credits,violations >>>;
}
