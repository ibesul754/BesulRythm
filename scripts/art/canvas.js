// Xbox WebView2 presentation backend for PaperSurface. No game state lives here.
// Read one little-endian float display list per frame, in Godot paint order.
(() => {
    const screen = document.createElement('canvas');
    const ctx = screen.getContext('2d', {alpha:false, willReadFrequently:true});
    if (!ctx) return;
    screen.id = 'parade-art';
    screen.style.cssText = 'position:fixed;inset:0;margin:auto;width:min(100vw,177.77778vh);height:min(100vh,56.25vw);pointer-events:none';
    document.body.appendChild(screen);
    document.getElementById('canvas').style.opacity='0';
    const colors = new Map(), textures = [];
    function color(rgb) {
        if (!colors.has(rgb)) colors.set(rgb, '#' + rgb.toString(16).padStart(6, '0'));
        return colors.get(rgb);
    }
    function resize(w) {
        screen.width = w;
        screen.height = w * 9 / 16;
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.lineJoin = 'round';
    }
    resize(768);
    // Ignore loading, app switches and single long stalls. Lower resolution
    // quickly on sustained pressure and restore detail after steady headroom.
    const widths=[640,768,960];
    let tier=1, count=0, elapsed=0, last=0, fast=0;
    function adapt(now) {
        const dt=now-last;
        last=now;
        if (dt<=0 || dt>500) { count=elapsed=fast=0; return; }
        elapsed+=dt;
        if (++count<30) return;
        const ms=elapsed/count;
        count=elapsed=0;
        fast=ms<18.5 ? fast+1 : 0;
        if (ms>32 && tier>0) resize(widths[--tier]);
        else if (fast>=6 && tier<widths.length-1) {
            resize(widths[++tier]);
            fast=0;
        }
    }
    function bytes(encoded) {
        if (Uint8Array.fromBase64) return Uint8Array.fromBase64(encoded);
        const s = atob(encoded), a = new Uint8Array(s.length);
        for (let i=0; i<s.length; i++) a[i] = s.charCodeAt(i);
        return a;
    }
    function outline(w, rgb) {
        if (w<=0) return;
        ctx.strokeStyle=color(rgb);
        ctx.lineWidth=w;
        ctx.stroke();
    }
    window.ParadeCanvas = {
        font(id, data) {
            const face = new FontFace('Parade'+id, bytes(data));
            document.fonts.add(face);
            face.load().catch(console.warn);
        },
        texture(id, data) {
            const image = new Image();
            image.src = 'data:image/png;base64,' + data;
            textures[id]=image;
        },
        paint(data, labels) {
            adapt(performance.now());
            const v = new Float32Array(bytes(data).buffer), strings = JSON.parse(labels);
            const k=screen.width/1280;
            let i=0, text=0;
            while (i<v.length) {
                const op=v[i++];
                if (op===0) {
                    ctx.setTransform(k*v[i++],k*v[i++],k*v[i++],k*v[i++],k*v[i++],k*v[i++]);
                    continue;
                }
                const rgb=v[i++], fill=color(rgb);
                ctx.globalAlpha=v[i++];
                ctx.fillStyle=fill;
                const x=v[i++], y=v[i++];
                switch(op) {
                    case 1: {
                        const w=v[i++],h=v[i++],edge=v[i++];
                        if (edge===0) ctx.fillRect(x,y,w,h);
                        else {
                            ctx.lineWidth=Math.max(1,edge);
                            ctx.strokeStyle=fill;
                            ctx.strokeRect(x,y,w,h);
                        }
                        break;
                    }
                    case 2: {
                        const bx=v[i++],by=v[i++],w=v[i++],dash=v[i++];
                        ctx.beginPath();
                        ctx.moveTo(x,y);
                        ctx.lineTo(bx,by);
                        if (dash>0) ctx.setLineDash([dash,dash]);
                        if (dash<0) ctx.lineCap='round';
                        outline(Math.max(w,1),rgb);
                        if (dash>0) ctx.setLineDash([]);
                        if (dash<0) ctx.lineCap='butt';
                        break;
                    }
                    case 3: {
                        const r=v[i++],a=v[i++],b=v[i++],w=v[i++];
                        ctx.beginPath();
                        ctx.arc(x,y,Math.max(0,r),a,b,b<a);
                        if (w===0) ctx.fill();
                        else outline(Math.max(1,w),rgb);
                        break;
                    }
                    case 4: case 5: case 6: {
                        const n=x, w=y, border=v[i++];
                        ctx.beginPath();
                        for (let j=0;j<n;j++) {
                            if (!j || (op===5 && !(j%2))) ctx.moveTo(v[i++],v[i++]);
                            else ctx.lineTo(v[i++],v[i++]);
                        }
                        if (op===6) {
                            ctx.closePath();
                            ctx.fill();
                            outline(w,border);
                        } else outline(w<0?1:w,rgb);
                        break;
                    }
                    case 7: {
                        const rx=v[i++],ry=v[i++],w=v[i++],border=v[i++];
                        ctx.beginPath();
                        ctx.ellipse(x,y,Math.abs(rx),Math.abs(ry),0,0,Math.PI*2);
                        ctx.fill();
                        outline(w,border);
                        break;
                    }
                    case 8: {
                        const w=v[i++],h=v[i++],r=v[i++],edge=v[i++],border=v[i++];
                        const off=Math.min(edge/2,Math.abs(w)/2,Math.abs(h)/2);
                        ctx.beginPath();
                        ctx.roundRect(x+off,y+off,w-2*off,h-2*off,Math.max(0,r-off));
                        ctx.fill();
                        outline(edge,border);
                        break;
                    }
                    case 9: {
                        const size=v[i++],w=v[i++],border=v[i++],font=v[i++],value=strings[text++];
                        ctx.font=size+'px Parade'+font+', sans-serif';
                        if (w>0) {
                            ctx.lineWidth=w;
                            ctx.strokeStyle=color(border);
                            ctx.strokeText(value,x,y);
                        }
                        ctx.fillText(value,x,y);
                        break;
                    }
                    case 10: {
                        const image=textures[x],top=v[i++],w=v[i++],h=v[i++];
                        if (image?.naturalWidth) ctx.drawImage(image,y,top,w,h);
                        break;
                    }
                    default: throw new Error('Unknown PaperSurface command '+op);
                }
            }
        }
    };
})();
