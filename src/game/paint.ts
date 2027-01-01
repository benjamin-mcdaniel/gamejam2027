import * as THREE from 'three';

/** The painted look (D-12). Smooths each frame into flat dabs of color with clean edges, then grades it. */
export function createPainter(renderer: THREE.WebGLRenderer) {
  const target = new THREE.WebGLRenderTarget(1, 1, { type: THREE.HalfFloatType, samples: 2 });
  const material = new THREE.ShaderMaterial({
    depthTest: false, depthWrite: false,
    uniforms: { frame: { value: target.texture }, texel: { value: new THREE.Vector2() }, reach: { value: 3 } },
    vertexShader: 'varying vec2 at;void main(){at=uv;gl_Position=vec4(position.xy,0.,1.);}',
    fragmentShader: `varying vec2 at;uniform sampler2D frame;uniform vec2 texel;uniform float reach;
vec3 pick(vec2 o){return min(texture2D(frame,at+o*texel).rgb,vec3(4.));}
float lum(vec3 c){return dot(c,vec3(.3,.59,.11));}
void main(){
  // Turn the brush along the edges around this pixel.
  float s=reach*.7,l=lum(pick(vec2(-s,0))),r=lum(pick(vec2(s,0))),d=lum(pick(vec2(0,-s))),u=lum(pick(vec2(0,s)));
  vec2 g=vec2(r-l,u-d);float a=length(g)>.004?atan(g.y,g.x):.6;mat2 turn=mat2(cos(a),sin(a),-sin(a),cos(a));
  vec3 best=vec3(0);float least=1e9;vec3 blend=vec3(0);float total=0.;
  for(int q=0;q<4;q++){
    vec2 side=vec2(q==0||q==3?1.:-1.,q<2?1.:-1.);vec3 m=vec3(0),m2=vec3(0);
    for(int i=0;i<4;i++)for(int j=0;j<4;j++){vec3 c=pick(turn*(vec2(float(i)*.75,float(j)*1.25)*side*reach/3.));m+=c;m2+=c*c;}
    m/=16.;float v=lum(abs(m2/16.-m*m)),w=1./(1e-5+pow(v*60.,3.));blend+=m*w;total+=w;
  }
  best=blend/total;
  vec3 c=best*.92;c=clamp(c*(2.51*c+.03)/(c*(2.43*c+.59)+.14),0.,1.);
  float v=lum(c);c=mix(vec3(v),c,1.18);
  c=mix(c*vec3(.95,.98,1.06),c*vec3(1.05,1.01,.93),smoothstep(.08,.6,v));
  c*=1.-.28*pow(length((at-.5)*vec2(1.05,1.)),2.)*2.;
  gl_FragColor=vec4(pow(c,vec3(.4545)),1.);}`,
  });
  const quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), material), scene = new THREE.Scene(), camera = new THREE.Camera();
  quad.frustumCulled = false; scene.add(quad);
  const size = new THREE.Vector2();
  return {
    draw(world: THREE.Scene, eye: THREE.Camera) {
      renderer.getDrawingBufferSize(size);
      if (target.width !== size.x || target.height !== size.y) target.setSize(size.x, size.y);
      material.uniforms.texel.value.set(1 / size.x, 1 / size.y);
      material.uniforms.reach.value = Math.max(1.6, size.y / 300);
      renderer.setRenderTarget(target); renderer.render(world, eye);
      renderer.setRenderTarget(null); renderer.render(scene, camera);
    },
    dispose() { target.dispose(); material.dispose(); quad.geometry.dispose(); },
  };
}
