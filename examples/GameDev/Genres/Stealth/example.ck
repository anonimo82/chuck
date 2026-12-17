// Move the guard along a patrol route. Trace the line of sight up to the first wall. Use d to advance and a period to wait.

"d.ddddd" => string moves;
if (me.args()) me.arg(0) => moves;
0 => int agent;
[6,5,4,5] @=> int patrol[];
[1,-1,-1,1] @=> int facing[];
for (0 => int i; i < moves.length(); i++) {
    if (moves.charAt(i)==100) agent++;
    i%patrol.size() => int step;
    patrol[step] => int guard;
    facing[step] => int direction;
    for (0 => int d; d <= 3; d++) {
        guard+d*direction => int cell;
        if (cell==3) break;
        if (cell==agent) {
            <<< "alert",agent >>>;
            me.exit();
        }
    }
    <<< "agent and guard positions",agent,guard >>>;
    if (agent >= 7) break;
}
