// Enemies follow a fixed path. Press b to build a tower. Each tower targets the enemy furthest along the path within its range.

"b..b......." => string mosse;
if (me.args()) me.arg(0) => mosse;
[0,-2,-4] @=> int x[];
[2,2,2] @=> int vita[];
[3,6] @=> int torri[];
2 => int crediti;
0 => int attive => int violazioni;
for (0 => int i; i < mosse.length(); i++) {
    if (mosse.charAt(i)==98 && attive<torri.size() && crediti>0) {
        attive++;
        crediti--;
    }
    for (0 => int n; n<x.size(); n++) if (vita[n]>0) x[n]++;
    for (0 => int t; t<attive; t++) {
        for (0 => int n; n<x.size(); n++) {
            if (vita[n]>0 && Math.fabs(x[n]-torri[t])<=1) {
                vita[n]--;
                if (!vita[n]) crediti++;
                break;
            }
        }
    }
    for (0 => int n; n<x.size(); n++) if (vita[n]>0 && x[n]>=9) {
        0 => vita[n];
        violazioni++;
    }
    <<< "credits and enemies at the base",crediti,violazioni >>>;
}
