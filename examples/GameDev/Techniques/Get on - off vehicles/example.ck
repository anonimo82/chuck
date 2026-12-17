// Route input to the vehicle while the character occupies the seat. On exit, look for a free position next to the vehicle.

3 => int vehicle;
2 => int rider;
1 => int aboard;
for (0 => int i; i < 5; i++) {
    if (i == 3 && vehicle+1 != 7) {
        vehicle+1 => rider;
        0 => aboard;
    }
    if (aboard) {
        vehicle++;
        vehicle => rider;
    }
    <<< "aboard, player, vehicle",aboard,rider,vehicle >>>;
}
