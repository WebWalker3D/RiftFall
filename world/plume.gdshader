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
render_mode unshaded, depth_draw_never, cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying flat float seed;

void vertex() {
	vec3 right = normalize(cross(vec3(0.,1.,0.),INV_VIEW_MATRIX[2].xyz));
	seed = dot(MODEL_MATRIX[3].xyz,vec3(.038,.054,.026));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(right,0.),vec4(0.,1.,0.,0.),
		vec4(cross(right,vec3(0.,1.,0.)),0.), MODEL_MATRIX[3]);
}

void fragment() {
	float rise = 1.-UV.y;
	vec2 p = vec2(UV.x-.5,UV.y);
	float wind = sin(seed+rise*3.+TIME*.47)*.08*rise+rise*rise*.19;
	p.x -= wind;
	vec2 q = p*vec2(.36,.65)+vec2(seed,TIME*.04);
	float cloud = texture(grain,q).r;
	float eddy = texture(grain,q*2.96-vec2(TIME*.017,.0)).r;
	float freckle = texture(grain,q*6.+eddy*.048).r;
	float swirl = cloud*.53 + eddy*.32 + freckle*.15;
	float width = .082+rise*.33;
	float edge = abs(p.x+(swirl-.5)*width*.96)/width;
	float fade = (1.-smoothstep(.42,1.,edge))*(1.-smoothstep(.01,.92,rise));
	float ash = smoothstep(.26,.69,swirl);
	float fire = (1.-smoothstep(.0,.21+swirl*.13,rise))*ash*2.;
	ALBEDO = mix(vec3(.018,.022,.03),vec3(.08,.071,.072),eddy);
	EMISSION = vec3(1.,.134,.01)*fire*fire;
	ALPHA = clamp(fade*ash*1.52,0.,.95);
}
