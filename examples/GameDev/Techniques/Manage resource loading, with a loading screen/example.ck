// Generate resources in chunks and yield time between them. Start the level only after all work is complete.

float table[128];
16 => int block;
for (0 => int start; start < table.size(); block +=> start) {
    for (start => int i; i < start+block; i++) Math.sin(i*2*pi/table.size()) => table[i];
    <<< "loading",100*(start+block)/table.size() >>>;
    16::ms => now;
}
<<< "level ready",table[32] >>>;
