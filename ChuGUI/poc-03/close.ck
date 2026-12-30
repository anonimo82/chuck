if(!PocQt.start()) me.exit();
1::second => now;
if(!PocQt.ready() || !PocQt.command(1)) me.exit();
1::second => now;
if(!PocQt.visible()) me.exit();
<<< "WINDOW_READY" >>>;
2::second => now;
if(PocQt.visible() || PocQt.failed() || PocQt.generation()!=1) me.exit();
<<< "CLOSE_OK", now / ms >>>;
