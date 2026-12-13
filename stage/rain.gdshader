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
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;
varying float fade;

void vertex() {
	float id = float(INSTANCE_ID);
	vec3 seed = fract(vec3(id) * vec3(.103121, .41239, .73679));
	seed = fract(seed * (seed.yzx * 21.17 + 9.7));
	vec3 fall = vec3(2.1, -17., .59) * (.86 + .29 * fract(id*.0973));
	vec3 box = vec3(26., 14., 26.);
	vec3 mid = mod(seed * box + TIME * fall - CAMERA_POSITION_WORLD, box) - box * .5;
	vec3 side = normalize(cross(fall, mid));
	float d = length(mid);
	vec3 v = mid + side * VERTEX.x * (.008 + .0019*d) + fall*VERTEX.y*(.011+.016*seed.z);
	fade = smoothstep(.85,3.6,d)*(1.-smoothstep(8.,12.8,d));
	fade *= smoothstep(.0,.3,mid.y+CAMERA_POSITION_WORLD.y);
	fade *= .052+.14*seed.z;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * v, 1.);
}

void fragment() {
	vec2 shape = 1.-abs(UV*2.-1.);
	ALBEDO = vec3(.54, .74, 1.);
	ALPHA = fade * shape.x * shape.y;
}
