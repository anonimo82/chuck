int surfaceA[8];
int surfaceB[8];
surfaceA @=> int front[];
surfaceB @=> int back[];
for (int frame; frame < 5; frame++) {
    for (int x; x < back.size(); x++) 0 => back[x];
    1 => back[frame];
    front @=> int previous[];
    back @=> front;
    previous @=> back;
    for (auto pixel : front) chout <= pixel;
    chout <= IO.newline();
    16::ms => now;
}
