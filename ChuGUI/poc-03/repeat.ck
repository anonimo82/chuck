fun int early() {
    repeat(5) { return 1; }
    return 0;
}
0 => int iterations;
repeat(8) {
    early();
    if(++iterations > 8) break;
}
<<< "REPEAT_ITERATIONS", iterations >>>;
