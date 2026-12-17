// Procedural first-person arena. w/s move, l/r turn, f fires, . waits.
["#########","#...#...#","#...#...#","#...#...#","#.......#","#.......#","#########"] @=> string map[];
[@(1.,0.,0.),@(0.,0.,1.),@(-1.,0.,0.),@(0.,0.,-1.)] @=> vec3 forward[];
@(1.5,1.5,1.5) => vec3 eye;
@(7.5,1.5,1.5) => vec3 sentry;
@(3.5,1.5,5.5) => vec3 supply;
"frwwwwlwwwwwwlff" => string controls;
if (me.args()) me.arg(0) => controls;

fun int blocked(vec3 position) {
    Math.floor(position.x) $ int => int column;
    Math.floor(position.z) $ int => int row;
    return row < 0 || row >= map.size() || column < 0 || column >= map[row].length()
        || map[row].charAt(column) == 35;
}

fun float wallDepth(vec3 start, vec3 ray, float reach) {
    for (0.05 => float depth; depth < reach; 0.05 +=> depth)
        if (blocked(start+ray*depth)) return depth;
    return reach;
}

fun float enemyDepth(vec3 start, vec3 ray) {
    sentry-start => vec3 offset;
    offset.dot(ray) => float along;
    0.35*0.35-offset.dot(offset)+along*along => float discriminant;
    if (discriminant < 0.0) return -1.0;
    along-Math.sqrt(discriminant) => float entry;
    if (entry > 0.0) return entry;
    along+Math.sqrt(discriminant) => float leave;
    if (leave > 0.0) return leave;
    return -1.0;
}

0 => int heading => int collected;
2 => int ammunition => int enemyHealth;
5 => int health;
for (int tick; tick < controls.length() && health > 0 && enemyHealth > 0; tick++) {
    controls.charAt(tick) => int action;
    if (action == 114) (heading+1)%4 => heading;
    if (action == 108) (heading+3)%4 => heading;
    forward[heading] => vec3 ray;
    if (action == 119 || action == 115) {
        eye + ray*(action == 119 ? 1.0 : -1.0) => vec3 next;
        if (!blocked(next)) next => eye;
        else <<< "Movement blocked by wall" >>>;
    }
    if (!collected && (eye-supply).magnitude() < 0.5) {
        1 => collected;
        2 +=> ammunition;
        <<< "Ammo picked up" >>>;
    }
    if (action == 102 && ammunition > 0) {
        ammunition--;
        enemyDepth(eye,ray) => float target;
        if (target > 0.0 && target < wallDepth(eye,ray,12.0)) {
            enemyHealth--;
            <<< "Sentry hit", target >>>;
        } else <<< "Shot blocked or missed" >>>;
    } else if (action == 102) <<< "Out of ammunition" >>>;
    eye-sentry => vec3 toPlayer;
    toPlayer.magnitude() => float distance;
    if (enemyHealth > 0 && tick % 3 == 2 && distance > 0.0 && distance < 4.5
        && wallDepth(sentry,toPlayer/distance,5.0) >= distance) {
        health--;
        <<< "Sentry fires back" >>>;
    }
    <<< "Eye", eye, "heading", heading, "wall depth", wallDepth(eye,ray,12.0),
        "ammo", ammunition, "health", health, "sentry health", enemyHealth >>>;
    80::ms => now;
}
if (!enemyHealth) <<< "Arena cleared" >>>;
else if (!health) <<< "Player defeated" >>>;
else <<< "Arena still active" >>>;
