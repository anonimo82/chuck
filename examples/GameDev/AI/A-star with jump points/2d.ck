// A* on a four-way grid with corridor jump points.
["#########","#S.....##","######.##","##.....G#","#########"] @=> string map[];
9 => int width;
45 => int size;
10 => int start;
34 => int goal;
[1,-1,9,-9] @=> int directions[];
int costs[size]; int parent[size]; int closed[size];
for (int i; i < size; i++) { 999 => costs[i]; -1 => parent[i]; }
0 => costs[start];
fun int free(int cell) {
    return cell >= 0 && cell < size && map[cell / width].charAt(cell % width) != 35;
}
fun int degree(int cell) {
    0 => int count;
    for (auto delta : directions) if (free(cell + delta)) count++;
    return count;
}
fun int estimate(int cell) {
    return Math.abs(cell % width - goal % width) + Math.abs(cell / width - goal / width);
}
while (true) {
    -1 => int best;
    for (int i; i < size; i++)
        if (!closed[i] && costs[i] < 999 && (best < 0 || costs[i] + estimate(i) < costs[best] + estimate(best))) i => best;
    if (best < 0 || best == goal) break;
    1 => closed[best];
    for (auto delta : directions) {
        best + delta => int cell;
        1 => int distance;
        if (!free(cell)) continue;
        while (cell != goal && degree(cell) == 2 && free(cell + delta)) {
            delta +=> cell;
            distance++;
        }
        if (costs[best] + distance < costs[cell]) {
            costs[best] + distance => costs[cell];
            best => parent[cell];
        }
    }
}
<<< "Path cost:", costs[goal] >>>;
for (goal => int cell; cell >= 0; parent[cell] => cell)
    <<< "Jump point (destination first):", cell % width, cell / width >>>;
