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
varying flat float phase;
varying float distance_to_eye;

void vertex() {
	phase = dot(MODEL_MATRIX[3].xyz,vec3(.031,.053,.024));
	distance_to_eye = distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
}

void fragment() {
	float h = 1. - UV.y;
	vec2 uv = vec2(UV.x, UV.y + TIME*.11) + phase;
	float puff = texture(grain,uv*.21).r;
	float eddy = texture(grain,uv*.47+vec2(TIME*.019,.0)).r;
	float mist = texture(grain,uv*1.18+vec2(.041,TIME*.09)).r;
	float density = puff*.48 + eddy*.34 + mist*.18;
	float width = .13+h*.34;
	float side = UV.x-.5+.059*sin(phase + h*5.73 + TIME*.74) + (density-.5)*.51;
	float core = 1.-smoothstep(.03,width,abs(side));
	float fade = (1.-smoothstep(.04,.94,h))*smoothstep(.0,.12,h);
	float rim = 1.-smoothstep(.32,.5,abs(UV.x-.5));
	ALBEDO = mix(vec3(.04,.045,.057),vec3(.4,.34,.29),density);
	EMISSION = vec3(1.45,.178,.028)*(1.-smoothstep(.05,.61,h));
	ALPHA = smoothstep(.27,.71,density)*fade*core*rim*.82*smoothstep(3.,9.,distance_to_eye);
}
