shader_type canvas_item;
float h1(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float ns(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h1(i),h1(i+vec2(1,0)),f.x),mix(h1(i+vec2(0,1)),h1(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a=0.5,s=0.0; for(int i=0;i<7;i++){ s+=a*ns(p); p=p*2.07+9.1; a*=0.5;} return s; }
float seg(vec2 p,vec2 a,vec2 b){ vec2 e=b-a,w=p-a; return length(w-e*clamp(dot(w,e)/dot(e,e),0.0,1.0)); }
float poly(vec2 p){ vec2 v[6]={vec2(0.10,-0.62),vec2(-0.34,0.10),vec2(-0.04,0.10),vec2(-0.14,0.62),vec2(0.34,-0.14),vec2(0.05,-0.14)}; float d=9.0,s=1.0; int j=5; for(int i=0;i<6;i++){ d=min(d,seg(p,v[i],v[j])); bvec3 c=bvec3(p.y>=v[i].y,p.y<v[j].y,(v[j].x-v[i].x)*(p.y-v[i].y)>(v[j].y-v[i].y)*(p.x-v[i].x)); if(all(c)||all(not(c))) s=-s; j=i; } return s*d; }
float box(vec2 p){ vec2 q=abs(p)-0.94+0.20; return length(max(q,0.0))+min(max(q.x,q.y),0.0)-0.20; }
float hgt(vec2 p){ float r=abs(length(p)-0.78)-0.055; float h=0.0; h+=smoothstep(0.0,-0.07,box(p))*0.09; h+=smoothstep(0.02,-0.035,r)*0.05; h+=smoothstep(0.02,-0.085,poly(p))*0.10; return h+fbm(p*22.0)*0.006; }
void fragment(){ vec2 p=(UV-0.5)*2.0; float e=0.006; vec3 n=normalize(vec3(hgt(p-vec2(e,0))-hgt(p+vec2(e,0)),hgt(p-vec2(0,e))-hgt(p+vec2(0,e)),e*2.6));
	float r=abs(length(p)-0.78)-0.055; float m=max(smoothstep(0.012,-0.004,poly(p)),smoothstep(0.012,-0.004,r));
	float br=fbm(vec2(p.x*3.0,p.y*90.0)); float wear=smoothstep(0.50,0.68,fbm(p*5.0+3.0)); 
	vec3 base=mix(vec3(0.050,0.055,0.058)*(0.7+0.6*br),mix(vec3(0.80,0.50,0.13),vec3(0.34,0.20,0.07),wear*0.75)*(0.75+0.4*br),m);
	vec3 L=normalize(vec3(-0.5,-0.75,0.75)); float df=max(dot(n,L),0.0); vec3 H=normalize(L+vec3(0,0,1)); float sp=pow(max(dot(n,H),0.0),mix(30.0,55.0,m)); float env=0.5-0.5*n.y;
	vec3 c=base*(0.30+1.25*df)+mix(vec3(0.30,0.34,0.38),vec3(1.0,0.78,0.42),m)*(sp*0.55+pow(env,5.0)*0.5)*(1.0-wear*0.5);
	float sc=smoothstep(0.985,1.0,ns(vec2(p.x*5.0+p.y*70.0,p.y*3.0-p.x*2.0))); c+=sc*0.14;
	COLOR=vec4(pow(c*1.25,vec3(0.80)),smoothstep(0.006,-0.006,box(p))); }
