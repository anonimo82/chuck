// Each click selects a hotspot. Use the inventory to unlock another hotspot. Pass :13 to try leaving without the prism.

"123" => string clic;
if (me.args()) me.arg(0) => clic;
0 => int prisma;
0 => int aperto;
for (0 => int i; i < clic.length(); i++) {
    clic.charAt(i) => int id;
    if (id == 49) <<< "The workbench bears a prism symbol." >>>;
    if (id == 50) {
        1 => prisma;
        <<< "Prism collected." >>>;
    }
    if (id == 51) {
        if (prisma) {
            1 => aperto;
            <<< "The prism opens the greenhouse." >>>;
            break;
        }
        <<< "The portal requires the prism." >>>;
    }
}
<<< "exit",aperto >>>;
