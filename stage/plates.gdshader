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
uniform sampler2D grain: repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 norms;
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norms=abs(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec2 p=norms.y>.5?world.xz:(norms.z>.5?world.xy:world.zy);
	float dirt=texture(grain,p*.045).r;
	float rough=texture(grain,p*.7).r;
	float chips=texture(grain,p*3.).r;
	vec2 gap=abs(fract(p*.5)-.5);
	float edge=max(gap.x,gap.y);
	float rivet=length(gap-.443);
	float lit=smoothstep(.465,.482,edge);
	float groove=smoothstep(.482,.493,edge);
	float paint=step(.448,edge)*step(edge,.456);
	vec3 base=mix(vec3(.044,.056,.077),vec3(.23,.21,.19),dirt);
	ALBEDO=base*(.33+rough+.4*chips)*(1.-groove*.94-paint*.62+lit*.47+step(rivet,.016)*.7);
	ROUGHNESS=.2+.52*rough;
	METALLIC=.48;
	NORMAL_MAP=vec3(.5+(rough-.5)*.19,.5+(chips-.5)*.16,1.);
}
