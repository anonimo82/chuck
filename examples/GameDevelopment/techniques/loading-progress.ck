// Generate resources in chunks and yield time between them. Start the level only after all work is complete.

float tabella[128];
16 => int blocco;
for (0 => int inizio; inizio < tabella.size(); blocco +=> inizio) {
    for (inizio => int i; i < inizio+blocco; i++) Math.sin(i*2*pi/tabella.size()) => tabella[i];
    <<< "loading",100*(inizio+blocco)/tabella.size() >>>;
    16::ms => now;
}
<<< "level ready",tabella[32] >>>;
