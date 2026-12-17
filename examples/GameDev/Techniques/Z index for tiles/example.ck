// Draw tiles in increasing layer order using an explicit array order.
["ground","bridge","actor","canopy"] @=> string tile[];
[0,5,4,8] @=> int depth[];
int drawn[tile.size()];
for (int pass; pass < tile.size(); pass++) {
    -1 => int candidate;
    for (int i; i < tile.size(); i++)
        if (!drawn[i] && (candidate < 0 || depth[i] < depth[candidate])) i => candidate;
    1 => drawn[candidate];
    <<< "Draw", depth[candidate], tile[candidate] >>>;
}
