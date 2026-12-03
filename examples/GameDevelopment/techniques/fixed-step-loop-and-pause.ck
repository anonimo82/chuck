// Accumulate frame time and simulate at a fixed step. Discard elapsed time while paused to prevent catch-up steps after resuming.

[16,24,16,16,33,16] @=> int frame[];
[0,0,1,1,0,0] @=> int pausa[];
0 => int accumulo;
0 => int passi;
for (0 => int i; i < frame.size(); i++) {
    frame[i]::ms => now;
    if (!pausa[i]) {
        frame[i] +=> accumulo;
        while (accumulo >= 16) {
            16 -=> accumulo;
            passi++;
        }
    }
    <<< "frame and simulation ticks",i,passi >>>;
}
