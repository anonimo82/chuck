// Walk along the stage with d/a, change lanes with w/s, and strike with j.
"ddjjwjjdddddjjsjjddd" => string commands;
if (me.args()) me.arg(0) => commands;

[3,3,7,8] @=> int enemyX[];
[0,1,1,0] @=> int enemyLane[];
[2,2,2,2] @=> int health[];
[2,2,2,3] @=> int enemyPower[];
[2,7] @=> int gate[];
12 => int playerHealth;
0 => int playerX => int lane => int encounter => int cameraX;
for (int tick; tick < commands.length() && playerHealth > 0 && playerX < 10; tick++) {
    commands.charAt(tick) => int action;
    if (action == 119) 1 => lane;
    if (action == 115) 0 => lane;
    2*encounter => int start;
    if (action == 106 && encounter < gate.size()) {
        for (start => int i; i < start+2; i++) {
            if (health[i] > 0 && lane == enemyLane[i] && Math.abs(enemyX[i]-playerX) <= 1) {
                health[i]--;
                <<< "Strike", i, "enemy health", health[i] >>>;
                break;
            }
        }
    }
    if (encounter < gate.size() && health[start]+health[start+1] == 0) {
        encounter++;
        <<< "Gate opened", encounter >>>;
    }
    if (action == 100 && (encounter == gate.size() || playerX < gate[encounter])) playerX++;
    if (action == 97 && playerX > cameraX) playerX--;
    Math.max(cameraX,playerX-2) => cameraX;
    if (encounter < gate.size() && tick % 4 == 3) {
        for (2*encounter => int i; i < 2*encounter+2; i++)
            if (health[i] > 0 && lane == enemyLane[i] && Math.abs(enemyX[i]-playerX) <= 1)
                Math.max(0,playerHealth-enemyPower[i]) => playerHealth;
    }
    <<< "Stage", playerX, "screen", playerX-cameraX, "lane", lane, "health", playerHealth >>>;
    80::ms => now;
}
if (playerX >= 10) <<< "Stage cleared" >>>;
else if (!playerHealth) <<< "Player defeated" >>>;
else <<< "Encounters cleared", encounter >>>;
