// Swap two adjacent gems and mark all matches before removing them. Apply gravity one column at a time and refill empty cells with a procedural sequence.

[1,1,2, 2,3,1, 3,2,3] @=> int grid[];
2 => int a;
5 => int b;
if (me.args() == 2) {
    Std.atoi(me.arg(0)) => a;
    Std.atoi(me.arg(1)) => b;
}
if (a < 0 || b < 0 || a >= 9 || b >= 9 || Math.fabs(a%3-b%3)+Math.fabs(a/3-b/3) != 1) me.exit();
grid[a] => int temporary;
grid[b] => grid[a];
temporary => grid[b];
int removed[9];
for (0 => int i; i < 3; i++) {
    if (grid[3*i] == grid[3*i+1] && grid[3*i] == grid[3*i+2])
        1 => removed[3*i] => removed[3*i+1] => removed[3*i+2];
    if (grid[i] == grid[i+3] && grid[i] == grid[i+6])
        1 => removed[i] => removed[i+3] => removed[i+6];
}
0 => int points;
for (0 => int x; x < 3; x++) {
    2 => int row;
    for (2 => int y; y >= 0; y--) {
        if (removed[y*3+x]) points++;
        else {
            grid[y*3+x] => grid[row*3+x];
            row--;
        }
    }
    while (row >= 0) {
        (x+row)%3+1 => grid[row*3+x];
        row--;
    }
}
if (!points) {
    grid[a] => grid[b];
    temporary => grid[a];
}
for (0 => int y; y < 3; y++) <<< grid[3*y],grid[3*y+1],grid[3*y+2] >>>;
<<< "score",points >>>;
