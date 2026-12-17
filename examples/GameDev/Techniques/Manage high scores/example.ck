// Insert the score only if it places on the leaderboard. Shift entries from the bottom up to avoid overwriting them.

[90,70,30] @=> int highScores[];
80 => int points;
for (0 => int i; i < highScores.size(); i++) {
    if (points > highScores[i]) {
        for (highScores.size()-1 => int j; j > i; j--) highScores[j-1] => highScores[j];
        points => highScores[i];
        break;
    }
}
for (0 => int i; i < highScores.size(); i++) <<< i+1,highScores[i] >>>;
