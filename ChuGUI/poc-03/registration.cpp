// Isolated metadata control. Never call these methods or load alongside the kit.
#include "chuck_dl.h"
#include <cstdio>
#include <cstring>
#include <initializer_list>

CK_DLL_SFUN(unused) { RETURN->v_int=0; }

CK_DLL_QUERY(RegistrationControl) {
    QUERY->setname(QUERY,"RegistrationControl");
    for(int i=0; i<CLASS_COUNT; ++i) {
        char name[32];
        std::snprintf(name,sizeof(name),"Probe%d",i);
        QUERY->begin_class(QUERY,name,"Object");
        for(const char *method : {"start","command","eventOnce","releaseEventAfterDelivery",
            "ready","failed","ack","generation","visible","clicks","dialogVisible","ticks",
            "overflow","rejected","apiVersion","eventSent"}) {
            QUERY->add_sfun(QUERY,unused,"int",method);
            if(!std::strcmp(method,"command")) QUERY->add_arg(QUERY,"int","code");
            if(!std::strcmp(method,"eventOnce")) QUERY->add_arg(QUERY,"Event","event");
        }
        if(!QUERY->end_class(QUERY)) return FALSE;
    }
    std::fprintf(stderr,"REGISTERED %d\n",CLASS_COUNT);
    return TRUE;
}
