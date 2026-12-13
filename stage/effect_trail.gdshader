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
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

instance uniform vec3 tint : source_color;
instance uniform float age = 0.0;
instance uniform float span = 0.0;

// A white centerline and two counterwound filaments race down a
// camera-facing strip. Phase uses distance so long casts keep their pitch.
void fragment(){
	float x = UV.x * 2. - 1.;
	float along = 1. - UV.y;
	float phase = along * span * 5. - age * 24.;
	float pulse = exp2(-160. * pow(abs(along - age * 1.68), 2.));
	float radius = .34 * sin(phase) * (1. - age);
	float wires = max(0., 1. - abs(abs(x) - abs(radius)) * 24.);
	float core = exp2(-92. * x * x);
	float bloom = exp2(-6. * x * x);
	ALBEDO = mix(tint, vec3(1.), .52 * core) * (1.45 + pulse);
	ALPHA = ((1. - age) * (1. - age)) *
		(4. * core + .7 * wires + bloom * (.42 + 3.7 * pulse));
}
