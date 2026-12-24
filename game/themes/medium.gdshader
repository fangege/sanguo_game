shader_type spatial;
render_mode cull_disabled;
uniform int kind;
uniform vec3 paint;
uniform vec4 motion;
uniform bool released=false;
varying vec3 pigment;
varying float steel;
vec2 roll(vec2 p,float a){
	float c=cos(a),s=sin(a);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}
void vertex(){
	pigment=UV.y>0.0?min(paint*UV.y,vec3(1.0)):COLOR.rgb;
	steel=COLOR.a;
	float t=motion.x,walk=motion.y,strike=motion.z,kick=motion.w;
	float phase=INSTANCE_CUSTOM.r*9.76;
	float stepper=sin(t+phase)*walk;
	int part=int(UV.x+.5);
	vec3 p=VERTEX;
	if(walk!=0. || strike!=0. || kick!=0. || released){
		if(kind==6){
			if(part==3 || part==4){
				vec2 axle=vec2(.786,-.174);
				p.yz=axle+roll(p.yz-axle,strike*1.20);
				NORMAL.yz=roll(NORMAL.yz,strike*1.20);
				if(part==4 && released){p=vec3(0.,.53,0.);}
			}else if(part==7){
				vec2 anchor=vec2(1.312,-.963);
				p.yz+=(roll(anchor,strike*1.20)-anchor)*smoothstep(.70,2.08,p.y);
			}else if(part==5){
				vec2 hub=vec2(.402,p.z>0.0?.809:-.763);
				p.yz=hub+roll(p.yz-hub,walk*t*.73);
				NORMAL.yz=roll(NORMAL.yz,walk*t*.73);
			}else if(part==6){
				p.z+=.20*stepper*sign(abs(p.x)-1.284)*(1.-smoothstep(.15,.71,p.y));
				p.y+=.06*abs(stepper);
				p.z-=.12*strike*smoothstep(.68,1.54,p.y);
			}
		}else if(kind>=4){
			// Diagonal pairs of hooves, independent of the rider's boots.
			float leg=sign(p.x*p.z)*(1.-smoothstep(.42,1.13,p.y))*smoothstep(.21,.52,abs(p.z));
			p.z+=leg*stepper*.32;
			p.y+=abs(leg)*max(0.,sign(leg)*cos(t+phase))*walk*.15;
			if(part==2){
				vec2 grip=kind==5?vec2(2.132,.316):vec2(2.13,.43);
				float a=strike*(kind==5?.55:.84);
				p.yz=grip+roll(p.yz-grip,a);
				NORMAL.yz=roll(NORMAL.yz,a);
			}
			p.z+=(strike*.13-kick*.18)*smoothstep(1.6,2.3,p.y);
			p.y+=.075*abs(stepper)*smoothstep(.0,1.,p.y);
		}else{
			if(part==1){
				float a=sign(p.x)*stepper*.48;
				p.yz=vec2(.697,0.)+roll(p.yz-vec2(.697,0.),a);
				NORMAL.yz=roll(NORMAL.yz,a);
			}
			if(part==2){
				float a=kind==0?.54:kind==1?-.18:kind==2?.61:-.11;
				a*=strike;
				p.yz=vec2(1.30,0.)+roll(p.yz-vec2(1.30,0.),a);
				NORMAL.yz=roll(NORMAL.yz,a);
				p.z+=strike*(kind==2?.14:.06);
			}
			p.z+=(.13*strike-.21*kick)*smoothstep(.70,1.32,p.y);
			p.y+=.064*abs(stepper);
		}
	}
	VERTEX=p;
}
void fragment(){
	vec3 base=OUTPUT_IS_SRGB ? pigment : pow(pigment,vec3(2.2));
	ALBEDO=base;
	ROUGHNESS=.78-.44*steel;
	METALLIC=.43*steel;
	EMISSION=.24*base+steel*vec3(.045,.055,.066);
}
