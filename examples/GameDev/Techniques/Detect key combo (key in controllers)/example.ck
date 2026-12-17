// Track the matched combo prefix and the timestamp of the last press. Reset the match when the time window expires.

["down", "right", "action"] @=> string sequence[];
["down", "down", "right", "action"] @=> string input[];
[0, 500, 620, 740] @=> int times[];
0 => int index;
for (0 => int i; i < input.size(); i++) {
    if (i > 0 && times[i] - times[i-1] > 250) 0 => index;
    if (input[i] == sequence[index]) index++;
    else if (input[i] == sequence[0]) 1 => index;
    else 0 => index;
    if (index == sequence.size()) {
        <<< "combo at ms", times[i] >>>;
        0 => index;
    }
}
