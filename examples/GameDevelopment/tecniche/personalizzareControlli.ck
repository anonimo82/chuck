// Translate each key to an action through a lookup table. Check whether a new binding is already in use before assigning it.

int azioni[0];
1 => azioni["A"];
2 => azioni["D"];
3 => azioni["SPA"];
"K" => string nuovo;
if (azioni[nuovo] == 0) {
    azioni["SPA"] => azioni[nuovo];
    0 => azioni["SPA"];
}
<<< "action for K and space", azioni[nuovo], azioni["SPA"] >>>;
