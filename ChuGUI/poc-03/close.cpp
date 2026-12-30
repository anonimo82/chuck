// The same WM_DELETE_WINDOW request a window manager sends on title-bar close.
#include <X11/Xlib.h>
#include <cstdlib>
int main(int argc, char **argv) {
    if(argc != 2) return 1;
    auto *d = XOpenDisplay(nullptr);
    if(!d) return 2;
    XEvent event{};
    auto &msg = event.xclient;
    msg.type = ClientMessage;
    msg.window = std::strtoul(argv[1], nullptr, 10);
    msg.message_type = XInternAtom(d, "WM_PROTOCOLS", False);
    msg.format = 32;
    msg.data.l[0] = XInternAtom(d, "WM_DELETE_WINDOW", False);
    msg.data.l[1] = CurrentTime;
    int ok = XSendEvent(d, msg.window, False, NoEventMask, &event);
    XCloseDisplay(d);
    return ok ? 0 : 3;
}
