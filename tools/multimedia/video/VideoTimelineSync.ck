@import "./VideoTimeline.ck";
@import "../midi/MediaTimecode.ck";

public class VideoTimelineSync {
    // Lag is the candidate's matching sample index minus the reference start.
    fun static int audioLag(AudioBuffer reference, AudioBuffer candidate, int channel,
                            int start, int count, int maxLag, float minimum, int result[]) {
        if(reference==null || candidate==null || result==null || result.size()!=1 ||
           !reference.loaded() || !candidate.loaded() ||
           reference.sampleRate()!=candidate.sampleRate() ||
           channel<0 || channel>=reference.channels() || channel>=candidate.channels() ||
           start<0 || count<8 || count>8192 || start>reference.frames()-count ||
           maxLag<0 || maxLag>32768 || count*(2*maxLag+1)>4000000 ||
           !(minimum>0 && minimum<=1)) return 0;
        Math.max(0,start-maxLag)$int=>int low;
        Math.min(candidate.frames()-count,start+maxLag)$int=>int high;
        if(low>high) return 0;
        float window[count], compare[high-low+count];
        0.0=>float sum;
        for(0=>int i;i<count;i++) {
            reference.valueAt(start+i,channel)=>window[i];
            window[i]+=>sum;
        }
        sum/count=>float mean;
        0.0=>float energy;
        for(0=>int i;i<count;i++) {
            mean-=>window[i];
            window[i]*window[i]+=>energy;
        }
        if(energy<=1e-12) return 0;
        for(0=>int i;i<compare.size();i++) candidate.valueAt(low+i,channel)=>compare[i];
        -2.0=>float best;
        int bestStart, tied;
        for(low=>int position;position<=high;position++) {
            0.0=>float xy;
            0.0=>float y;
            0.0=>float yy;
            for(0=>int i;i<count;i++) {
                compare[position-low+i]=>float value;
                value+=>y;
                value*value+=>yy;
                window[i]*value+=>xy;
            }
            yy-y*y/count=>float variance;
            if(variance<=1e-12) continue;
            xy/Math.sqrt(energy*variance)=>float score;
            if(score>best+0.000000001) {
                score=>best;
                position=>bestStart;
                0=>tied;
            } else if(Math.fabs(score-best)<=0.000000001) 1=>tied;
        }
        if(tied || best+0.000000001<minimum) return 0;
        bestStart-start=>result[0];
        return 1;
    }

    // Rate codes match MediaTimecode: 24, 25, 29.97 DF, 30.
    fun static int timecodeFrame(string label, int code) {
        if(label.length()!=11 || label.charAt(2)!=58 || label.charAt(5)!=58 ||
           label.charAt(8)!=(code==2?59:58)) return -1;
        int numbers[4];
        for(0=>int i;i<4;i++) {
            label.charAt(i*3)-48=>int first;
            label.charAt(i*3+1)-48=>int trailing;
            if(first<0 || first>9 || trailing<0 || trailing>9) return -1;
            first*10+trailing=>numbers[i];
        }
        if(!MediaTimecode.valid(@(numbers[0],numbers[1],numbers[2],numbers[3]),code)) return -1;
        (code==0?24:code==1?25:30)=>int nominal;
        numbers[0]*60+numbers[1]=>int minutes;
        return (minutes*60+numbers[2])*nominal+numbers[3] -
               (code==2?2*(minutes-minutes/10):0);
    }

    fun static string timecodeLabel(int frame, int code) {
        if(frame<0 || code<0 || code>3) return "";
        (code==0?24:code==1?25:30)=>int nominal;
        if(code==2) {
            frame%2589408=>frame;
            frame/17982=>int blocks;
            frame%17982=>int remainder;
            18*blocks+=>frame;
            if(remainder>=2) 2*((remainder-2)/1798)+=>frame;
        } else (frame % (86400*nominal))=>frame;
        frame/nominal=>int elapsed;
        return twoDigits(elapsed/3600)+":"+twoDigits(elapsed/60%60)+":"+
               twoDigits(elapsed%60)+(code==2?";":":")+twoDigits(frame%nominal);
    }

    fun static string twoDigits(int value) {
        return (value<10?"0":"")+Std.itoa(value);
    }

    // Relative position on a shared time-of-day clock, with midnight wrap.
    fun static int timecodeOffset(string reference, string camera, int code, int result[]) {
        if(result==null || result.size()!=1) return 0;
        timecodeFrame(reference,code)=>int origin;
        timecodeFrame(camera,code)=>int position;
        if(origin<0 || position<0) return 0;
        timecodeFrame(code==2?"23:59:59;29":(code==0?"23:59:59:23":
            code==1?"23:59:59:24":"23:59:59:29"),code)+1=>int dayFrames;
        position-origin=>int offset;
        if(offset>dayFrames/2) dayFrames-=>offset;
        if(offset< -dayFrames/2) dayFrames+=>offset;
        offset=>result[0];
        return 1;
    }

    fun static int fileOffset(VideoClip reference, VideoClip camera, int code, int result[]) {
        return reference!=null && camera!=null &&
               timecodeOffset(reference.fileTag("timecode"),camera.fileTag("timecode"),code,result);
    }

    // Each camera source starts at its synchronized position on the timeline.
    fun static int cameras(VideoTimeline timeline, int track, int ids[],
                           int origins[], int starts[], int end) {
        if(timeline==null || ids==null || origins==null || starts==null ||
           ids.size()!=origins.size() || ids.size()!=starts.size() || ids.size()<1 ||
           ids.size()>256 || track<0 || track>=timeline.tracks.size() ||
           timeline.tracks[track].regions.size()!=0 || end>1000000000) return 0;
        MediaTimelinePlaylist result;
        for(0=>int i;i<ids.size();i++) {
            ids[i]=>int id;
            (i+1==ids.size()?end:starts[i+1])-starts[i]=>int length;
            starts[i]-origins[i]=>int offset;
            if(id<0 || id>=timeline.sources.size() || origins[i]< -1000000000 ||
               origins[i]>1000000000 || starts[i]<0 || starts[i]>=end ||
               length<1 || offset<0 || offset>timeline.sources[id].length-length ||
               result.add(id,offset,starts[i],length)<0) return 0;
            1.0=>result.at(i).opacity;
        }
        result @=> timeline.tracks[track];
        return 1;
    }
}
