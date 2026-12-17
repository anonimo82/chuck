// Insert the score only if it places on the leaderboard. Shift entries from the bottom up to avoid overwriting them.

[90,70,30] @=> int record[];
80 => int punti;
for (0 => int i; i < record.size(); i++) {
    if (punti > record[i]) {
        for (record.size()-1 => int j; j > i; j--) record[j-1] => record[j];
        punti => record[i];
        break;
    }
}
for (0 => int i; i < record.size(); i++) <<< i+1,record[i] >>>;
