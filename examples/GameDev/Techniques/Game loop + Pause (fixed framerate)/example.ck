// Accumulate frame time and simulate at a fixed step. Discard elapsed time while paused to prevent catch-up steps after resuming.

[16,24,16,16,33,16] @=> int frame[];
[0,0,1,1,0,0] @=> int paused[];
0 => int accumulated;
0 => int steps;
for (0 => int i; i < frame.size(); i++) {
    frame[i]::ms => now;
    if (!paused[i]) {
        frame[i] +=> accumulated;
        while (accumulated >= 16) {
            16 -=> accumulated;
            steps++;
        }
    }
    <<< "frame and simulation ticks",i,steps >>>;
}
