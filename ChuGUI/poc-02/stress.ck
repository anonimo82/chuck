SinOsc tone => dac;
440 => tone.freq;
0.015 => tone.gain;
now + 40::second => time finish;
Event notification;
0 => int delivered;
fun void receive() {
    notification => now;
    1 => delivered;
}
fun void check(int ok) {
    if(!ok || PocQt.failed()) {
        <<< "POC_FAIL", PocQt.failed(), PocQt.ack(), PocQt.clicks() >>>;
        me.exit();
    }
}
check(PocQt.start());
2::second => now;
check(PocQt.ready() && PocQt.command(1) && PocQt.command(3));
1::second => now;
check(PocQt.visible() && PocQt.dialogVisible());
spork ~ receive();
1::ms => now;
check(PocQt.eventOnce(notification));
499::ms => now;
check(delivered && PocQt.eventSent() == 1 && PocQt.releaseEventAfterDelivery());
0 => int accepted;
repeat(512) PocQt.command(6) +=> accepted;
1::second => now;
check(accepted > 0 && accepted < 512 && PocQt.overflow() == 512-accepted);
check(PocQt.ack() == accepted+3 && PocQt.clicks() == accepted);
PocQt.ticks() => int previous;
repeat(33) {
    repeat(50) {
        check(PocQt.command(6));
        20::ms => now;
    }
    check(PocQt.ticks() > previous && PocQt.visible() && PocQt.dialogVisible());
    PocQt.ticks() => previous;
}
500::ms => now;
check(PocQt.command(4));
500::ms => now;
check(!PocQt.visible() && PocQt.command(2));
500::ms => now;
check(!PocQt.dialogVisible() && !PocQt.rejected() && PocQt.ack()==accepted+1655);
check(PocQt.clicks()==accepted+1650);
<<< "STRESS_STATS", accepted, PocQt.overflow(), PocQt.clicks(), PocQt.ack(), previous, delivered >>>;
finish => now;
<<< "STRESS_DONE" >>>;
