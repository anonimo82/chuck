// Save a snapshot when the checkpoint activates. Restore the selected variables on respawn.

4 => int x;
20 => int coins;
x => int spawn;
coins => int savedCoins;
x + 5 => x;
coins + 7 => coins;
<<< "before the fall", x, coins >>>;
spawn => x;
savedCoins => coins;
<<< "respawn", x, coins >>>;
