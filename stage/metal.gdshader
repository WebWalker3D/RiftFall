// Copyright (c) 2026 Blaine Bouvier
// SPDX-License-Identifier: CPAL-1.0
//
// The contents of this file are subject to the Common Public Attribution License Version 1.0
// (the "License"); you may not use this file except in compliance with the License. You may
// obtain a copy of the License at https://opensource.org/license/CPAL-1.0. The License is
// based on the Mozilla Public License Version 1.1 but Sections 14 and 15 have been added to
// cover use of software over a computer network and provide for limited attribution for the
// Original Developer. In addition, Exhibit A has been modified to be consistent with Exhibit
// B.
// Software distributed under the License is distributed on an "AS IS" basis, WITHOUT WARRANTY
// OF ANY KIND, either express or implied. See the License for the specific language governing
// rights and limitations under the License.
// The Original Code is Riftfall.
// The Original Developer is the Initial Developer.
// The Initial Developer of the Original Code is Blaine Bouvier. All portions of the code
// written by Blaine Bouvier are Copyright (c) 2026 Blaine Bouvier. All Rights Reserved.

shader_type spatial;
uniform vec3 tint:source_color;
uniform vec3 flux:source_color;
uniform sampler2D patina:repeat_enable,filter_linear_mipmap;
varying vec3 local;
varying vec3 surface;
void vertex(){
	// Preserve normal world lighting, compress viewmodel depth to avoid clipping.
	local=VERTEX;
	surface=abs(NORMAL);
	POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
	POSITION.z=mix(POSITION.z,POSITION.w,.91);
}
void fragment(){
	vec2 p=surface.y>.51 ? local.xz : (surface.x>.51?local.zy:local.xy);
	vec2 uv=vec2(p.x,p.y*1.65);
	float a=texture(patina,uv*.52).r;
	float b=texture(patina,uv*3.6).r;
	float scratch=texture(patina,uv*vec2(5.,.15)).r;
	float ridge=smoothstep(.465,.5,abs(local.y))*(1.-surface.y);
	float nick=smoothstep(.6,.77,scratch)*smoothstep(.55,.7,b);
	float edge=smoothstep(.54,.91,ridge*.6+a*.45+b*.42);
	vec3 steel=vec3(.46,.46,.445);
	float wear=clamp(nick+edge,0.,1.);
	ALBEDO=mix(tint*(.42+.53*a+.72*b),steel,wear);
	ROUGHNESS=clamp(.2+.24*a+.21*b-.12*wear,.22,.7);
	METALLIC=mix(.47,.72,wear);
	EMISSION=flux*2.0;
}
