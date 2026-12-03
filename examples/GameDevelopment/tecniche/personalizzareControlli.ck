// Traduci ogni tasto in un'azione usando una mappa. Prima di assegnare un nuovo tasto verifica che non sia già in uso.

int azioni[0];
1 => azioni["A"];
2 => azioni["D"];
3 => azioni["SPA"];
"K" => string nuovo;
if (azioni[nuovo] == 0) {
    azioni["SPA"] => azioni[nuovo];
    0 => azioni["SPA"];
}
<<< "azione per K e spazio", azioni[nuovo], azioni["SPA"] >>>;
