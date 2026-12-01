public class AudioPathAlignment {
    UGen @ inputs[0];
    UGen @ outputs[0];
    Delay @ delays[0];

    fun int connect(UGen sources[], UGen sinks[], int latencies[]) {
        if(sources==null || sinks==null || latencies==null || sources.size()<1 ||
           sources.size()>64 || sources.size()!=sinks.size() ||
           sources.size()!=latencies.size()) return 0;
        0=>int longest;
        for(0=>int i; i<sources.size(); i++) {
            if(sources[i]==null || sinks[i]==null || sources[i]==sinks[i] ||
               latencies[i]<0 || latencies[i]>192000) return 0;
            Math.max(longest,latencies[i]) $ int=>longest;
        }
        disconnect();
        for(0=>int i; i<sources.size(); i++) {
            Delay line;
            (longest-latencies[i]+1)::samp=>line.max;
            (longest-latencies[i])::samp=>line.delay;
            sources[i]=>line=>sinks[i];
            inputs << sources[i];
            outputs << sinks[i];
            delays << line;
        }
        return 1;
    }

    fun void disconnect() {
        for(0=>int i; i<delays.size(); i++) {
            inputs[i] =< delays[i];
            delays[i] =< outputs[i];
        }
        inputs.clear();
        outputs.clear();
        delays.clear();
    }
}
