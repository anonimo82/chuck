// Map horizontal position to step height. Allow the move if the height difference is within the step limit.

[0.0,0.2,0.4,0.6,1.4] @=> float quota[];
0 => int x;
while (x+1 < quota.size() && quota[x+1]-quota[x] <= 0.25) {
    x++;
    <<< "step",x,quota[x] >>>;
}
<<< "step too high at",x+1 >>>;
