// Salva uno snapshot quando si attiva il checkpoint. Al respawn ripristina le variabili che avevi deciso di salvare.

4 => int x;
20 => int monete;
x => int spawn;
monete => int moneteSalvate;
x + 5 => x;
monete + 7 => monete;
<<< "prima della caduta", x, monete >>>;
spawn => x;
moneteSalvate => monete;
<<< "respawn", x, monete >>>;
