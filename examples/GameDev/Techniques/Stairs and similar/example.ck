// Map horizontal position to step height. Allow the move if the height difference is within the step limit.

[0.0,0.2,0.4,0.6,1.4] @=> float elevation[];
0 => int x;
while (x+1 < elevation.size() && elevation[x+1]-elevation[x] <= 0.25) {
    x++;
    <<< "step",x,elevation[x] >>>;
}
<<< "step too high at",x+1 >>>;
