// Xbox WebView2 presentation backend for PaperSurface. No game state lives here.
// Read one little-endian float display list per frame, in Godot paint order.
(() => {
    const screen = document.createElement('canvas');
    let ctx = screen.getContext('2d', {alpha:false, desynchronized:true});
    if (!ctx) return;
    screen.id = 'parade-art';
    screen.style.cssText = 'position:fixed;inset:0;margin:0;width:100vw;height:100vh;pointer-events:none';
    document.body.appendChild(screen);
    document.getElementById('canvas').style.opacity='0';
    const colors = new Map(), textures = [], prints = new Map();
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
    resize(1920);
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
        // Cache vector backgrounds at display density. Keep a bounded set of
        // transparent layers, independently of the song and imported textures.
        clearPrints() {prints.clear();},
        bake(id,w,h,data) {
            const layer=document.createElement('canvas');
            layer.width=Math.ceil(w*1.5);
            layer.height=Math.ceil(h*1.5);
            const main=ctx;
            try {
                ctx=layer.getContext('2d');
                ctx.lineJoin='round';
                this.paint(data,'[]');
            } finally {ctx=main;}
            prints.set(id,layer);
        },
        paint(data, labels) {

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
                        ctx.direction=/[ء-ي]/.test(value)?'rtl':'ltr';
                        ctx.font=size+'px Parade'+font+', sans-serif';
                        if (w>0) {
                            ctx.lineWidth=w;
                            ctx.strokeStyle=color(border);
                            ctx.strokeText(value,x,y);
                        }
                        ctx.fillText(value,x,y);
                        break;
                    }
                    case 11: {
                        const layer=prints.get(x),top=v[i++],w=v[i++],h=v[i++];
                        ctx.drawImage(layer,y,top,w,h);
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
