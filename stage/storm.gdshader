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

shader_type sky;
render_mode disable_fog;
uniform sampler2D sky_texture: source_color,filter_linear,repeat_enable;

void sky() {
	vec3 ray = normalize(EYEDIR);
	vec2 uv = vec2(.5 + atan(ray.x,-ray.z)*.15915494,.5-asin(clamp(ray.y,-1.,1.))*.31830989);
	uv.y = .5+(uv.y-.5)*1.36;
	vec3 clouds = texture(sky_texture,vec2(uv.x,clamp(uv.y,.001,.999))).rgb;
	float glow = smoothstep(.55,1.,clouds.r);
	COLOR = clouds*(.86+glow*.84+pow(clouds.g,4.)*2.5) + vec3(.014,.022,.034);
}
