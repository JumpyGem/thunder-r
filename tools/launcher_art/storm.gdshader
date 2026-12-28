shader_type canvas_item;
float h1(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float ns(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*f*(f*(f*6.0-15.0)+10.0); return mix(mix(h1(i),h1(i+vec2(1,0)),f.x),mix(h1(i+vec2(0,1)),h1(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p,int o){ float a=0.5,s=0.0; mat2 m=mat2(vec2(0.8,0.6),vec2(-0.6,0.8)); for(int i=0;i<o;i++){ s+=a*ns(p); p=m*p*2.03+17.3; a*=0.5;} return s; }
float cloud(vec2 p){ vec2 q=vec2(fbm(p,6),fbm(p+vec2(5.2,1.3),6)); return fbm(p+1.9*q,9); }
float ridge(float x,float s,float f){ float r=0.0,a=0.5; for(int i=0;i<8;i++){ r+=a*(1.0-abs(2.0*ns(vec2(x*f,s))-1.0)); f*=2.1; a*=0.47;} return r; }
float bolt(vec2 p,float x0,float s,float top,float bot,float lean){ float t=(p.y-top)/(bot-top); float out_=max(-t,0.0)+max(t-1.0,0.0); t=clamp(t,0.0,1.0); float x=x0+lean*t+(fbm(vec2(p.y*7.0,s),7)-0.5)*0.22*smoothstep(0.0,0.15,t)+(ns(vec2(p.y*60.0,s+3.0))-0.5)*0.012; return length(vec2(p.x-x,out_*(bot-top))); }
void fragment(){
	vec2 uv=UV; vec2 p=vec2((uv.x-0.5)*1.81,uv.y);
	float hz=0.70; float dd=hz-p.y; float d=0.5*(dd+sqrt(dd*dd+0.0012)); 
	vec2 c=vec2(p.x/(d+0.30),1.0/(d+0.30))*vec2(1.15,1.7)+vec2(0.0,p.y*1.6);
	float n=cloud(c); float n2=cloud(c+vec2(-0.10,0.09)); 
	float lit=clamp((n-n2)*3.2+0.42,0.0,1.0);
	float dens=smoothstep(0.30,0.78,n);
	vec3 col=mix(vec3(0.20,0.235,0.27),vec3(0.022,0.028,0.036),dens); col*=0.45+1.0*lit;
	float low=exp(-d*7.0); col=mix(col,vec3(0.40,0.27,0.17)*(0.55+0.6*n),low*0.75);
	vec2 b0=vec2(0.42,0.33); float g=exp(-length((p-b0)*vec2(1.0,0.8))*3.4);
	col+=vec3(0.50,0.62,0.85)*g*(0.25+1.5*lit)*(1.15-dens*0.75);
	float w=0.0012; float b=bolt(p,0.36,2.0,-0.06,0.76,0.10); float bb=bolt(p,0.40,9.0,0.37,0.60,-0.20); float bc=bolt(p,0.415,14.0,0.42,0.66,0.17);
	vec3 bl=vec3(0.80,0.88,1.0);
	col+=bl*(smoothstep(w*2.2,w*0.4,b)*1.6+0.0035/(b+0.004)*0.35+0.011/(b+0.05)*0.6);
	col+=bl*(smoothstep(w*1.2,0.0,bb)*0.7+0.0012/(bb+0.004)*0.25)+bl*(smoothstep(w*1.2,0.0,bc)*0.7+0.0012/(bc+0.004)*0.25);
	for(int i=0;i<4;i++){ float fi=float(i); float base=0.735+fi*0.052; float hh=(0.10-0.012*fi); float y=base-(ridge(p.x+fi*3.7,fi*11.0+4.0,1.3+fi*0.55)-0.55)*hh*1.6;
		y-= (fi>1.5?1.0:0.0)*pow(ns(vec2(p.x*(150.0-fi*20.0),fi*7.0)),2.0)*0.016*smoothstep(0.35,0.6,ns(vec2(p.x*5.0,fi)));
		float m=smoothstep(y-0.0012,y+0.0012,p.y); vec3 hazec=mix(vec3(0.20,0.165,0.135),vec3(0.009,0.011,0.013),pow((fi+1.0)/4.0,0.6));
		float tex=fbm(p*vec2(18.0,46.0)*(1.0+fi*0.4)+fi*9.0,7); hazec*=0.65+0.7*tex; hazec+=vec3(0.10,0.13,0.18)*exp(-abs(p.x-0.46)*4.0)*(1.0-fi/4.0)*tex;
		hazec=mix(hazec,vec3(0.17,0.14,0.115),(1.0-fi/4.0)*0.35*smoothstep(y,y+0.09,p.y)); col=mix(col,hazec,m); }
	float sm=0.0; for(int i=0;i<3;i++){ float fi=float(i); float sx=vec3(-0.62,-0.38,0.02)[i]; float k=clamp((0.80-p.y)/0.55,0.0,1.0); float cx=sx+k*k*0.34+(fbm(vec2(p.y*5.0,fi*4.0),5)-0.5)*0.16*k; float wd=0.010+0.095*k; float q=smoothstep(wd,wd*0.1,abs(p.x-cx+(fbm(p*14.0+fi,6)-0.5)*0.10*k)); sm=q*(1.0-k)*step(p.y,0.80); col=mix(col,vec3(0.030,0.029,0.029)*(0.6+1.3*fbm(p*20.0,7)),sm*0.85); float fl=exp(-length((p-vec2(sx,0.80))*vec2(1.0,1.7))*34.0); col+=vec3(1.0,0.42,0.12)*fl*0.95; }
	col*=1.0-0.62*smoothstep(0.35,1.15,length((uv-0.5)*vec2(1.25,1.15)));
	col*=mix(1.0,0.34,smoothstep(0.72,0.98,uv.y));
	col=(col*(2.51*col+0.03))/(col*(2.43*col+0.59)+0.14); col=pow(max(col*0.80,vec3(0)),vec3(0.95));
	col+=(h1(uv*vec2(1520.0,840.0))-0.5)*0.022;
	COLOR=vec4(col,1.0);
}
