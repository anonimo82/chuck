// Exercise incomplete registrations without a compiler or external plugins.
#include "chuck_dl.h"
#include <cassert>
#include <cstdio>

CK_DLL_CTOR(probeCtor) { std::puts( "CTOR_OK" ); }
CK_DLL_DTOR(probeDtor) { std::puts( "DTOR_OK" ); }
CK_DLL_MFUN(probeMethod) { RETURN->v_int=1; }

#ifdef __CHUCK_CHUGIN__
CK_DLL_SFUN(probeStatic) { RETURN->v_int=GET_NEXT_INT(ARGS); }
CK_DLL_QUERY(RegistrationLifetime)
{
    QUERY->setname( QUERY, "RegistrationLifetime" );
    QUERY->begin_class( QUERY, "LifetimeProbe", "Object" );
    QUERY->add_ctor( QUERY, probeCtor );
    QUERY->add_dtor( QUERY, probeDtor );
    QUERY->add_mfun( QUERY, probeMethod, "int", "read" );
    QUERY->add_sfun( QUERY, probeStatic, "int", "echoValue" );
    QUERY->add_arg( QUERY, "int", "value" );
    if( !QUERY->end_class(QUERY) ) return FALSE;
#ifdef REJECT_DUPLICATE
    QUERY->begin_class( QUERY, "LifetimeProbe", "Object" );
    if( QUERY->end_class(QUERY) ) return FALSE;
    std::puts( "DUPLICATE_REJECTED" );
    return FALSE;
#else
    return TRUE;
#endif
}
#else
static void describe( Chuck_DL_Query & q )
{
    q.begin_class( &q, "Unfinished", NULL );
    q.add_ctor( &q, probeCtor );
    q.add_arg( &q, "int", "value" );
    q.add_dtor( &q, probeDtor );
    q.add_mfun( &q, probeMethod, "int", "read" );
}

int main()
{
    for( int i = 0; i < 100; ++i )
    {
        Chuck_DL_Query q( NULL );
        describe( q );
        describe( q );
        describe( q );
        // Abandon an open nested class or close only the innermost child.
        if( i%2 ) assert( q.end_class(&q) );
        q.clear();
        assert( q.stack.empty() && !q.curr_class && !q.curr_func && !q.curr_var );
        q.clear();
        describe( q ); // destruction also cleans an unclosed root
    }
    std::puts( "QUERY_LIFETIME_OK rounds=100" );
}
#endif
