// Advance enemies toward the player and resolve shots in the current lane. Use a/d to move the ship, j to fire, and a period to wait.

"ja.jddj" => string moves;
if (me.args()) me.arg(0) => moves;
[5,4,6] @=> int enemies[];
1 => int lane;
0 => int points;
for (0 => int i; i < moves.length(); i++) {
    moves.charAt(i) => int t;
    Math.max(0,Math.min(2,lane+(t==100)-(t==97))) $ int => lane;
    if (t==106 && enemies[lane]>0) {
        -1 => enemies[lane];
        points++;
    }
    for (0 => int n; n < enemies.size(); n++) {
        if (enemies[n]<=0) continue;
        enemies[n]--;
        if (enemies[n]==0 && n==lane) {
            <<< "collision" >>>;
            me.exit();
        }
    }
    <<< "lane and score",lane,points >>>;
}
