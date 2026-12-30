// Isolated ALSA build. Exercise the public factory without Qt or devices.
#include "chuck_vm.h"
#include "chuck_dl.h"
#include "util_buffers.h"
#include "midiio_rtmidi.h"
#include "hidio_sdl.h"
#include <cassert>
#include <cstdio>
#include <thread>

struct ProbeVM : Chuck_VM
{
    size_t attached() const { return m_event_buffers.size(); }
};

struct Producer
{
    ProbeVM * vm;
    CBufferSimple * buffer;
    std::thread worker;
    bool stopped = false;
};

static void stopProducer( void * userdata )
{
    Producer & p = *static_cast<Producer *>( userdata );
    // MIDI and HID have already removed their entries. A final message
    // remains pending until teardown. No consumer runs in this probe.
    assert( p.vm->attached() == 3 );
    p.worker.join();
    Chuck_Event * event = NULL;
    assert( p.buffer->get( &event, 1 ) == 1 );
    p.stopped = true;
}

int main()
{
    auto api = Chuck_DL_Api::instance();
    for( int i = 0; i < 100; ++i )
    {
        ProbeVM vm;
        assert( vm.initialize( 48000, 2, 2, 0, FALSE ) );
        MidiInManager::m_event_buffers[&vm] = vm.create_event_buffer();
        HidInManager::m_event_buffers[&vm] = vm.create_event_buffer();
        auto external = vm.create_event_buffer();
        auto detached = api->vm->create_event_buffer( &vm );
        vm.detach_event_buffer_without_delete( detached );
        vm.destroy_event_buffer( api->vm->create_event_buffer( &vm ) );
        auto pending = api->vm->create_event_buffer( &vm );
        Producer p;
        p.vm = &vm;
        p.buffer = api->vm->create_event_buffer( &vm );
        vm.register_callback_on_shutdown( stopProducer, &p );
        // A null sentinel is never dispatched, only copied as a pointer.
        assert( api->vm->queue_event( &vm, NULL, 1, pending ) );
        p.worker = std::thread( [&] {
            assert( api->vm->queue_event( &vm, NULL, 1, p.buffer ) );
        } );
        assert( vm.shutdown() && p.stopped );
        assert( !MidiInManager::m_event_buffers.count( &vm ) );
        assert( !HidInManager::m_event_buffers.count( &vm ) );
        assert( vm.attached() == 1 );
        vm.destroy_event_buffer( external );
        delete detached;
        assert( vm.attached() == 0 && !vm.shutdown() );
    }
    std::puts( "BUFFER_LIFETIME_OK vm=100" );
}
