// Rank racers by cumulative lap progress. Use the dot product with the local track tangent to detect wrong-way travel.

[2,1,2,2] @=> int laps[];
[0.4,0.9,0.7,0.1] @=> float progress[];
0 => int driver;
1 => int position;
for (0 => int i; i < laps.size(); i++) {
    if (laps[i]+progress[i] > laps[driver]+progress[driver]) position++;
}
@(-2.0,1.0,0.0) => vec3 speed;
@(1.0,0.0,0.0) => vec3 tangent;
<<< "position", position, "wrong way", speed.dot(tangent) < -0.1 >>>;
