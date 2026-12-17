for (9 => int y; y >= 0; y--) {
    "" => string row;
    for (int x; x < 36; x++) {
        (4.0 + 1.5*Math.sin(x*0.23) + Math.cos(x*0.49)) $ int => int surface;
        (y <= surface ? "#" : " ") +=> row;
    }
    chout <= row <= IO.newline();
}
