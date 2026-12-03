// Ogni clic seleziona un hotspot. Usa l'inventario per sbloccare un secondo hotspot. Passa :13 per provare a uscire senza il prisma.

"123" => string clic;
if (me.args()) me.arg(0) => clic;
0 => int prisma;
0 => int aperto;
for (0 => int i; i < clic.length(); i++) {
    clic.charAt(i) => int id;
    if (id == 49) <<< "Il banco porta il simbolo di un prisma." >>>;
    if (id == 50) {
        1 => prisma;
        <<< "Prisma raccolto." >>>;
    }
    if (id == 51) {
        if (prisma) {
            1 => aperto;
            <<< "Il prisma apre la serra." >>>;
            break;
        }
        <<< "Il portale richiede il prisma." >>>;
    }
}
<<< "uscita",aperto >>>;
