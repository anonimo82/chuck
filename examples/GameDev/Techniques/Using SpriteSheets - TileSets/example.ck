// Packaged two-frame strip in row-major order. Each frame is 3x3.
["010101","111010","010101"] @=> string atlas[];
[0,1,1,0] @=> int tileMap[];
for (int y; y < 3; y++) {
    "" => string row;
    for (auto tile : tileMap)
        for (int x; x < 3; x++)
            atlas[y].substring(tile*3+x,1) +=> row;
    chout <= row <= IO.newline();
}
