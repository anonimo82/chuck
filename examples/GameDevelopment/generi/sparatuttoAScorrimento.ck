// Fai scendere gli avversari e risolvi il tiro nella corsia corrente. a/d spostano l'astronave, j spara, il punto attende.

"ja.jddj" => string mosse;
if (me.args()) me.arg(0) => mosse;
[5,4,6] @=> int nemici[];
1 => int corsia;
0 => int punti;
for (0 => int i; i < mosse.length(); i++) {
    mosse.charAt(i) => int t;
    Math.max(0,Math.min(2,corsia+(t==100)-(t==97))) $ int => corsia;
    if (t==106 && nemici[corsia]>0) {
        -1 => nemici[corsia];
        punti++;
    }
    for (0 => int n; n < nemici.size(); n++) {
        if (nemici[n]<=0) continue;
        nemici[n]--;
        if (nemici[n]==0 && n==corsia) {
            <<< "collisione" >>>;
            me.exit();
        }
    }
    <<< "corsia e punti",corsia,punti >>>;
}
