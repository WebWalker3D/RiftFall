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
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying flat vec4 tint;
varying flat float seed;
varying flat float falloff;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 right = normalize(cross(vec3(0.,1.,0.), INV_VIEW_MATRIX[2].xyz));
	vec3 facing = cross(right,vec3(0.,1.,0.));
	vec3 eye = CAMERA_POSITION_WORLD-center;
	falloff = smoothstep(1.3,5.,length(eye.xz)) * (1.-smoothstep(42.,86.,length(eye)));
	tint = INSTANCE_CUSTOM;
	seed = dot(center,vec3(.07,.29,.18));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(right*length(MODEL_MATRIX[0].xyz),0.),
		vec4(0.,length(MODEL_MATRIX[1].xyz),0.,0.),
		vec4(facing,0.),vec4(center,1.));
}

void fragment() {
	float x = UV.x-.5;
	float y = UV.y;
	vec2 flow = vec2(x,y)*vec2(.76,.43)+vec2(seed-.052*TIME,.16*TIME);
	float cloud = texture(grain,flow).r;
	float filament = texture(grain,flow*3.9-vec2(0.,TIME*.21)).r;
	float smoke = cloud*.7 + filament*.3;
	float alpha;
	if (tint.a > .5) {
		// Droplets in the widening pool under a lamp.
		float d = abs(x)/(.124+.39*y);
		float beam = (1.-smoothstep(.0,1.,d))*(1.-smoothstep(.0,.98,y));
		alpha = beam*(.105+.12*smoke);
		alpha += .43*exp(-38.*length(vec2(x*.37,y)));
	} else {
		// Drifting white steam vented at curb height.
		float swirl = x + (cloud-.49)*.21 + .19*(1.-y);
		float v = abs(swirl)/(.082+.28*(1.-y));
		float volume = (1.-smoothstep(.0,1.,v))*smoothstep(.03,1.,y);
		alpha = volume*smoothstep(.18,.83,smoke)*.59;
	}
	ALBEDO = tint.rgb;
	ALPHA = alpha*falloff;
}
