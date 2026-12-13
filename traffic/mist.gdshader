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
render_mode cull_disabled, blend_add, unshaded, depth_draw_never;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		normalize(INV_VIEW_MATRIX[0])*length(MODEL_MATRIX[0].xyz),
		normalize(INV_VIEW_MATRIX[1])*length(MODEL_MATRIX[1].xyz),
		normalize(INV_VIEW_MATRIX[2])*length(MODEL_MATRIX[2].xyz),
		MODEL_MATRIX[3]);
}

void fragment() {
	float fade = 1.-smoothstep(.02,.5,length(UV-.5));
	ALBEDO = COLOR.rgb;
	ALPHA = fade*fade*COLOR.a;
}
