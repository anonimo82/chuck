// Save a snapshot when the checkpoint activates. Restore the selected variables on respawn.

4 => int x;
20 => int monete;
x => int spawn;
monete => int moneteSalvate;
x + 5 => x;
monete + 7 => monete;
<<< "before the fall", x, monete >>>;
spawn => x;
moneteSalvate => monete;
<<< "respawn", x, monete >>>;
