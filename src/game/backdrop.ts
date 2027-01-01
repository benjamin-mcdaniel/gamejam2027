/** The menu background: a contour map you can only partly see (D-09). Plain WebGL, so the menu opens fast. */
const FRAG = `precision highp float;uniform vec2 size,eye;uniform float time;
float h(vec2 p){p=fract(p*vec2(234.34,435.345));p+=dot(p,p+34.23);return fract(p.x*p.y);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*f*(f*(f*6.-15.)+10.);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float land(vec2 p){float v=0.,a=.55;for(int i=0;i<5;i++){v+=a*n(p);p=mat2(1.6,1.2,-1.2,1.6)*p+3.1;a*=.47;}return v;}
float band(float v,float w){float d=abs(fract(v-.5)-.5);return 1.-smoothstep(w*.6,w*1.6,d);}
void main(){vec2 p=(gl_FragCoord.xy-.5*size)/size.y;vec2 q=p*2.3+vec2(4.2,1.7)+time*vec2(.006,.004);
float e=land(q),px=2.3/size.y,g=length(vec2(land(q+vec2(px,0))-e,land(q+vec2(0,px))-e));
float fine=band(e*26.,g*26.*.8),bold=band(e*5.2,g*5.2*1.5);
float d=length((p-eye)*vec2(.85,1.)),wob=(n(p*3.+time*.05)-.5)*.16,seen=1.-smoothstep(.16,.62,d+wob);
float sea=1.-smoothstep(.40,.405,e);
vec3 dark=vec3(.030,.042,.058),low=vec3(.055,.16,.17),high=vec3(.44,.34,.20);
vec3 c=mix(low,high,smoothstep(.40,.78,e));c=mix(c,vec3(.03,.085,.13),sea);
vec2 L=vec2(land(q+vec2(.03,0))-e,land(q+vec2(0,.03))-e);c*=1.+clamp(dot(L,vec2(-9.,9.)),-.55,.75)*(1.-sea);
vec3 line=mix(vec3(.55,.90,.84),vec3(1.,.84,.56),smoothstep(.5,.72,e));
c=c*.62+line*(fine*.20+bold*.55)*(1.-sea*.75);
vec3 o=dark+line*(bold*.075+fine*.018)*(1.-sea);o=mix(o,c,seen);
o+=vec3(.25,.75,.68)*exp(-abs(d+wob-.47)*26.)*.05;
gl_FragColor=vec4(o+(h(gl_FragCoord.xy)-.5)*.012,1.);}`;

export function startBackdrop(canvas: HTMLCanvasElement) {
  const gl = canvas.getContext('webgl', { antialias: false, powerPreference: 'low-power' });
  let running = false, still = false, queued = false, last = 0;
  const eye = { x: 0.32, y: 0.02 }, want = { ...eye };
  const uniforms: Record<string, WebGLUniformLocation | null> = {};
  if (gl) {
    const program = gl.createProgram()!;
    for (const [type, src] of [[gl.VERTEX_SHADER, 'attribute vec2 p;void main(){gl_Position=vec4(p,0.,1.);}'], [gl.FRAGMENT_SHADER, FRAG]] as const) {
      const s = gl.createShader(type)!; gl.shaderSource(s, src); gl.compileShader(s);
      if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) console.error(gl.getShaderInfoLog(s));
      gl.attachShader(program, s);
    }
    gl.linkProgram(program); gl.useProgram(program);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0); gl.bindAttribLocation(program, 0, 'p'); gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
    for (const u of ['size', 'eye', 'time']) uniforms[u] = gl.getUniformLocation(program, u);
  }
  const draw = (now: number) => {
    queued = false;
    if (!gl || !running) return;
    // 30 frames a second at a modest size is plenty for a background.
    if (now - last > 32 || still) {
      last = now;
      const k = Math.min(1, 1100 / innerWidth), w = Math.round(innerWidth * k), h = Math.round(innerHeight * k);
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; gl.viewport(0, 0, w, h); }
      eye.x += (want.x - eye.x) * (still ? 1 : 0.07); eye.y += (want.y - eye.y) * (still ? 1 : 0.07);
      gl.uniform2f(uniforms.size, w, h); gl.uniform2f(uniforms.eye, eye.x, eye.y); gl.uniform1f(uniforms.time, still ? 0 : now / 1000);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
    }
    if (!still) ask();
  };
  const ask = () => { if (!queued && running) { queued = true; requestAnimationFrame(draw); } };
  const look = (x: number, y: number) => { want.x = (x - innerWidth / 2) / innerHeight; want.y = (innerHeight / 2 - y) / innerHeight; ask(); };
  addEventListener('pointermove', e => look(e.clientX, e.clientY));
  addEventListener('resize', ask);
  return {
    run(on: boolean) { running = on; canvas.hidden = !on; ask(); },
    still(on: boolean) { still = on; ask(); },
  };
}
