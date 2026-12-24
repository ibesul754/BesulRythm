// Single-threaded WebView2 cannot reliably refill the stream mixer from a
// busy render thread. Submit complete clips to Web Audio and read its clock.
(() => {
    const ctx = new AudioContext({latencyHint:'interactive'});
    const gain = ctx.createGain();
    gain.connect(ctx.destination);
    const effects = new Map(), playing = new Set();
    let rate=1, epoch=0, started=0, offset=0, track=null, source=null, loop=false, paused=false;
    let previousKey='', previous=null;
    const bytes = data => {
        if (Uint8Array.fromBase64) return Uint8Array.fromBase64(data);
        const raw=atob(data), out=new Uint8Array(raw.length);
        for(let i=0;i<out.length;i++) out[i]=raw.charCodeAt(i);
        return out;
    };
    function pcm(data, hz, channels) {
        const samples=new Int16Array(bytes(data).buffer);
        const buffer=ctx.createBuffer(channels,samples.length/channels,hz);
        for(let c=0;c<channels;c++) {
            const dst=buffer.getChannelData(c);
            for(let i=0,j=c;i<dst.length;i++,j+=channels) dst[i]=samples[j]/32768;
        }
        return buffer;
    }
    function silence() {
        if (source) {source.stop();source.disconnect();source=null;}
        for (const s of playing) s.stop();
        playing.clear();
    }
    function position() {
        return source ? offset + rate*Math.max(0,ctx.currentTime-started) : offset;
    }
    function launch(buffer) {
        track=buffer;
        if (paused) return;
        if (ctx.state==='suspended') ctx.resume();
        const node=ctx.createBufferSource();
        node.buffer=track;
        node.playbackRate.value=rate;
        node.loop=loop;
        node.connect(gain);
        started=ctx.currentTime+.016;
        node.start(started,loop?offset%track.duration:Math.min(offset,track.duration));
        source=node;
    }
    let demo=null, demoEpoch=0, demoGain=ctx.createGain();
    demoGain.connect(ctx.destination);
    function cancelDemo() {
        demoEpoch++;
        if (demo) { demo.stop(); demo.disconnect(); demo=null; }
    }
    window.ParadeAudio={
        cancelDemo,
        demoReady() {return !!demo;},
        demoLevel(level) {demoGain.gain.setTargetAtTime(level,ctx.currentTime,.012);},
        audition(key,data,hz,channels,begin) {
            cancelDemo();
            const id=demoEpoch;
            const ready=buffer=>{
                if(id!==demoEpoch) return;
                previous=buffer;
                previousKey=key;
                const node=ctx.createBufferSource();
                node.buffer=buffer;
                node.connect(demoGain);
                demoGain.gain.cancelScheduledValues(ctx.currentTime);
                demoGain.gain.value=0;
                node.start(0,begin,7.15);
                demo=node;
            };
            if(this.has(key)) { ready(previous); return; }
            previous=null;
            previousKey="";
            if(hz) ready(pcm(data,hz,channels));
            else ctx.decodeAudioData(bytes(data).buffer).then(ready).catch(()=>{ if(id===demoEpoch) cancelDemo(); });
        },
        stop() {
            cancelDemo();
            epoch++;
            silence();
            track=null;
            offset=0;
            paused=false;
            this.failed=false;
        },
        has(key) {return !!key && key===previousKey && !!previous;},
        speed(speed) {rate=speed;},
        play(key,data,hz,channels,repeating,volume,speed=1,begin=0) {
            rate=speed;
            this.stop();
            offset=begin;
            loop=repeating;
            this.volume(volume);
            if (key!==previousKey) { previous=null; previousKey=""; }
            const id=epoch;
            const ready=buffer=>{
                if(id!==epoch) return;
                if(key) {previous=buffer;previousKey=key;}
                launch(buffer);
            };
            if (this.has(key)) ready(previous);
            else if (hz) ready(pcm(data,hz,channels));
            else ctx.decodeAudioData(bytes(data).buffer).then(ready).catch(()=>{
                if(id===epoch) this.failed=true;
            });
        },
        volume(level) {gain.gain.value=level;},
        pause(value) {
            if (value===paused) return;
            paused=value;
            if(value) {offset=position();silence();}
            else if(track) launch(track);
        },
        position,
        latency() {return (ctx.outputLatency||0)+(ctx.baseLatency||0);},
        ended() {return !loop && !!source && position()>=track.duration+this.latency();},
        ready() {return !!source && ctx.state==='running';},
        failed:false,
        register(id,data,hz,channels) {effects.set(id,pcm(data,hz,channels));},
        effect(id,pitch,level,at) {
            const clip=effects.get(id);
            if (!clip) return;
            const node=ctx.createBufferSource(), vol=ctx.createGain();
            node.buffer=clip;
            node.playbackRate.value=pitch;
            vol.gain.value=level;
            node.connect(vol);
            vol.connect(ctx.destination);
            node.onended=()=>{playing.delete(node);node.disconnect();vol.disconnect();};
            playing.add(node);
            node.start(at<0||!source?0:Math.max(ctx.currentTime,started+(at-offset)/rate));
        }
    };
    for (const e of ['keydown','pointerdown']) window.addEventListener(e,()=>{
        if(ctx.state==='suspended') ctx.resume();
    });
})();
