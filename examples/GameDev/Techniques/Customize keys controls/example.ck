// Translate each key to an action through a lookup table. Check whether a new binding is already in use before assigning it.

int actions[0];
1 => actions["A"];
2 => actions["D"];
3 => actions["SPA"];
"K" => string nextValue;
if (actions[nextValue] == 0) {
    actions["SPA"] => actions[nextValue];
    0 => actions["SPA"];
}
<<< "action for K and space", actions[nextValue], actions["SPA"] >>>;
