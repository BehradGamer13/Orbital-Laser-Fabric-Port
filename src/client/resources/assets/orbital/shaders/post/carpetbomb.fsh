#version 330
#extension GL_ARB_separate_shader_objects : require
struct Frame {
    mat4x4 view;
    mat4x4 projection;
    mat4x4 inverse_view;
    mat4x4 inverse_projection;
    vec4 camera_position;
    vec4 resolution;
    vec4 time;
    vec4 sun;
    vec4 sky_color;
    vec4 fog_color;
    vec4 view_params;
    vec4 mod_params[4];
    vec4 camera_rest;
    mat4x4 previous_view;
    mat4x4 previous_projection;
    vec4 previous_camera_position;
};
struct StageIn {
    vec4 position;
    vec2 uv;
};
struct Piece {
    vec3 c;
    vec3 u;
    float k;
    float glow;
    float alive;
    vec4 tide;
    float r;
};
struct BhLens {
    bool on;
    bool captured;
    bool hit;
    vec3 bent;
    float trans;
    vec3 acc;
    float rmin;
    vec3 p;
    vec3 v;
    float w;
};
struct MsFrame {
    vec2 c;
    vec2 ax;
    vec2 sd;
    float y0_;
    float shift;
    float sx;
    float sz;
    float sy;
    float px;
};
struct MsHit {
    float t;
    vec2 q;
    float h;
    int kind;
};
struct CpChunk {
    vec3 p;
    vec3 v;
    float s;
    float live;
};
struct CpLit {
    vec4 l0_;
    vec4 l1_;
    vec2 r;
};
struct CpOut {
    vec4 c;
    vec4 e;
};
const float RAY_DEPTH = 2e-5;
const uint TUNE_SLOTS = 16u;
const float TAU = 6.2831855;
const float T_FIRE = 4.0;
const float PILLAR_R = 40.0;
const float PILLAR_A0_ = 0.5235988;
const float SIGIL_R1_ = 31.0;
const float HOLE_H = 28.0;
const float BH_END = 10.0;
const float BH_RS = 3.6;
const float DISK_IN = 2.6;
const float DISK_OUT = 9.0;
const float LENS_R = 12.0;
const int DEBRIS = 160;
const int MET_N = 72;
const float MET_SPAN = 120.0;
const float BIG_T = 13.5;
const float BIG_R = 16.0;
const float MET_V = 150.0;
const float MET_A = 45.0;
const float MET_ENTRY = 5.0;
const float BIG_V = 260.0;
const float MET_END = 34.0;
const float CLOUD_Y = 192.0;
const float MS_H = 420.0;
const float MS_ARRIVE = 3.0;
const float MS_SNAP = 0.167;
const float MS_IN = 0.28;
const float MS_WARP = 0.45;
const float MS_BEAM = 8.0;
const float MS_HIT = 8.2;
const float MS_SWEEP0_ = 10.0;
const float MS_SWEEP1_ = 19.0;
const float MS_CUT = 20.0;
const float MS_LEAVE = 23.0;
const float MS_OUT = 0.3;
const float MS_END = 32.0;
const float MS_FAR = 24000.0;
const float MS_COAST = 14.0;
const float MS_SHUTTER = 0.0417;
const float TRENCH_L = 100.0;
const float MS_HL = 560.0;
const float MS_HW = 250.0;
const float MS_CHAMFER = 50.0;
const float MS_TAPER = 220.0;
const float MS_TIP = 70.0;
const float MS_EM_X = 70.0;
const float MS_EYE_R = 46.0;
const float MS_EYE_UP = 18.0;
const float MS_FOCUS = 70.0;
const float MS_TIER_B = 28.0;
const float MS_TIER_C = 56.0;
const float MS_TOP = 150.0;
const vec4 MS_HANGAR = vec4(-290.0, 0.0, 90.0, 100.0);
const float MS_HANGAR_UP = 115.0;
const float CP_LEN = 37.5;
const float CP_FADE = 7.0;
const float CP_V = 343.0;
const uint CP_B = 16u;
const uint CP_BW = 8u;
const uint CP_HF = 1024u;
const uint CP_DB = 10496u;
const uint CP_DW = 10u;
const int CP_DPB = 24;
const int CP_NMAX = 14;
const float CP_HB = 632.0;
const float CP_FR = 30.0;
const float CP_FH = 58.0;
const int CP_NF = 18;

uniform sampler2D _group_0_binding_0_fs;

uniform sampler2D _group_0_binding_1_fs;


vec4 orbitalSceneLod(sampler2D s, vec2 uv, float lod) {
    return textureLod(s, vec2(uv.x, 1.0 - uv.y), lod);
}

layout(std140) uniform Frame_block_0Fragment { Frame _group_0_binding_4_fs; };

uniform usampler2D _group_0_binding_5_fs;

float cp_cap = 1000000000.0;

vec4 cp_fq[18] = vec4[18](vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.0));

vec4 cp_ft0_ = vec4(0.0);

vec4 cp_ft1_ = vec4(0.0);

vec4 cp_fsk = vec4(0.0);

layout(location = 0) in vec2 _vs2fs_location0;
layout(location = 0) out vec4 _fs2p_location0;

uint md_len() {
    uvec2 d_10 = uvec2(textureSize(_group_0_binding_5_fs, 0).xy);
    return (d_10.x * d_10.y);
}

uint md_at(uint i_1) {
    uvec4 _e10 = texelFetch(_group_0_binding_5_fs, ivec2(int((i_1 & 4095u)), int((i_1 >> 12u))), 0);
    return _e10.x;
}

float depth_at(vec2 uv) {
    float _e4 = textureLod(_group_0_binding_1_fs, vec2(uv.x, 1.0 - uv.y), 0.0).r;
    return _e4;
}

float depth_px(ivec2 q) {
    vec4 _e7 = _group_0_binding_4_fs.resolution;
    float _e10 = depth_at(((vec2(q) + vec2(0.5)) * _e7.zw));
    return _e10;
}

bool is_sky(float depth) {
    return (depth <= 0.0);
}

float linear_depth(float depth_1) {
    float n_3 = _group_0_binding_4_fs.view_params.x;
    float f_10 = _group_0_binding_4_fs.view_params.y;
    return ((n_3 * f_10) / ((depth_1 * (f_10 - n_3)) + n_3));
}

vec3 view_position(vec2 uv_1, float depth_2) {
    vec4 ndc = vec4(((uv_1.x * 2.0) - 1.0), (1.0 - (uv_1.y * 2.0)), depth_2, 1.0);
    mat4x4 _e16 = _group_0_binding_4_fs.inverse_projection;
    vec4 p_28 = (_e16 * ndc);
    return (p_28.xyz / vec3(p_28.w));
}

vec3 world_offset(vec2 uv_2, float depth_3) {
    mat4x4 _e4 = _group_0_binding_4_fs.inverse_view;
    vec3 _e5 = view_position(uv_2, depth_3);
    return (_e4 * vec4(_e5, 1.0)).xyz;
}

float luminance(vec3 c) {
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

vec3 srgb_to_linear(vec3 c_1) {
    vec3 lo_1 = (c_1 / vec3(12.92));
    vec3 hi = pow(((c_1 + vec3(0.055)) / vec3(1.055)), vec3(2.4));
    return mix(hi, lo_1, lessThanEqual(c_1, vec3(0.04045)));
}

vec3 linear_to_srgb(vec3 c_2) {
    vec3 lo_2 = (c_2 * 12.92);
    vec3 hi_1 = ((1.055 * pow(c_2, vec3(0.41666666))) - vec3(0.055));
    return mix(hi_1, lo_2, lessThanEqual(c_2, vec3(0.0031308)));
}

float tune_knob(uint slot, float d) {
    bool local = false;
    bool local_1 = false;
    uint _e2 = md_len();
    if (!((_e2 < 17u))) {
        uint _e10 = md_at((_e2 - 1u));
        local = (_e10 != 1414876741u);
    } else {
        local = true;
    }
    bool _e14 = local;
    if (!(_e14)) {
        local_1 = (slot >= TUNE_SLOTS);
    } else {
        local_1 = true;
    }
    bool _e21 = local_1;
    if (_e21) {
        return d;
    }
    uint _e27 = md_at((((_e2 - 1u) - TUNE_SLOTS) + slot));
    return uintBitsToFloat(_e27);
}

float target_x() {
    float _e4 = _group_0_binding_4_fs.mod_params[0].x;
    return _e4;
}

float target_y() {
    float _e4 = _group_0_binding_4_fs.mod_params[0].y;
    return _e4;
}

float target_z() {
    float _e4 = _group_0_binding_4_fs.mod_params[0].z;
    return _e4;
}

float anchor_x() {
    float _e4 = _group_0_binding_4_fs.mod_params[1].x;
    return _e4;
}

float anchor_z() {
    float _e4 = _group_0_binding_4_fs.mod_params[1].y;
    return _e4;
}

float wing_a() {
    float _e4 = _group_0_binding_4_fs.mod_params[1].z;
    return _e4;
}

float laser() {
    float _e4 = _group_0_binding_4_fs.mod_params[1].w;
    return _e4;
}

float seed_v() {
    float _e4 = _group_0_binding_4_fs.mod_params[2].x;
    return _e4;
}

float intensity_v() {
    float _e4 = _group_0_binding_4_fs.mod_params[2].y;
    return max(_e4, 0.05);
}

float capture() {
    float _e4 = _group_0_binding_4_fs.mod_params[2].z;
    return _e4;
}

float block_y() {
    float _e4 = _group_0_binding_4_fs.mod_params[2].w;
    return _e4;
}

int approach() {
    float _e4 = _group_0_binding_4_fs.mod_params[3].x;
    return int((_e4 + 0.5));
}

vec3 ship_tint(vec3 c_3) {
    mat3x3 m = mat3x3(vec3(0.25, 0.25, 0.25), vec3(0.62, 0.65, 0.68), vec3(0.1, 0.1, 0.1));
    float _e5 = _group_0_binding_4_fs.mod_params[3].w;
    int i_21 = int((_e5 + 0.5));
    if ((i_21 <= 0)) {
        return c_3;
    }
    switch(i_21) {
        case 1: {
            m = mat3x3(vec3(0.2, 0.35, 0.0), vec3(1.0, 0.1, 0.03), vec3(0.0, 0.0, 0.2));
            break;
        }
        case 2: {
            m = mat3x3(vec3(0.2, 0.3, 0.0), vec3(1.0, 0.55, 0.05), vec3(0.0, 0.0, 0.15));
            break;
        }
        case 3: {
            m = mat3x3(vec3(0.1, 0.1, 0.2), vec3(0.12, 0.45, 1.0), vec3(0.0, 0.1, 0.3));
            break;
        }
        case 4: {
            m = mat3x3(vec3(0.2, 0.2, 0.1), vec3(0.7, 0.12, 1.0), vec3(0.0, 0.0, 0.3));
            break;
        }
        default: {
            break;
        }
    }
    mat3x3 _e77 = m;
    return (_e77 * c_3);
}

int arrival_style() {
    float _e4 = _group_0_binding_4_fs.mod_params[3].y;
    return int((_e4 + 0.5));
}

float hash21_(vec2 p) {
    return fract((sin(dot(p, vec2(127.1, 311.7))) * 43758.547));
}

float hash31_(vec3 p_1) {
    return fract((sin(dot(p_1, vec3(127.1, 311.7, 74.7))) * 43758.547));
}

float vnoise(vec2 p_2) {
    vec2 i_22 = floor(p_2);
    vec2 f_11 = fract(p_2);
    vec2 u_7 = ((f_11 * f_11) * (vec2(3.0) - (2.0 * f_11)));
    float _e10 = hash21_(i_22);
    float _e15 = hash21_((i_22 + vec2(1.0, 0.0)));
    float _e20 = hash21_((i_22 + vec2(0.0, 1.0)));
    float _e25 = hash21_((i_22 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_7.x), mix(_e20, _e25, u_7.x), u_7.y);
}

float fbm(vec2 p_3) {
    vec2 o_3 = vec2(17.3, 9.1);
    vec2 q1_ = ((p_3 * 2.03) + o_3);
    vec2 q2_ = ((q1_ * 2.03) + o_3);
    vec2 q3_ = ((q2_ * 2.03) + o_3);
    vec2 q4_ = ((q3_ * 2.03) + o_3);
    float _e16 = vnoise(p_3);
    float _e19 = vnoise(q1_);
    float _e23 = vnoise(q2_);
    float _e27 = vnoise(q3_);
    float _e31 = vnoise(q4_);
    return (((((0.5 * _e16) + (0.25 * _e19)) + (0.125 * _e23)) + (0.0625 * _e27)) + (0.03125 * _e31));
}

float vnoise3_(vec3 p_4) {
    vec3 i_23 = floor(p_4);
    vec3 f_12 = fract(p_4);
    vec3 u_8 = ((f_12 * f_12) * (vec3(3.0) - (2.0 * f_12)));
    float _e10 = hash31_(i_23);
    float _e16 = hash31_((i_23 + vec3(1.0, 0.0, 0.0)));
    float a_16 = mix(_e10, _e16, u_8.x);
    float _e24 = hash31_((i_23 + vec3(0.0, 1.0, 0.0)));
    float _e30 = hash31_((i_23 + vec3(1.0, 1.0, 0.0)));
    float b_19 = mix(_e24, _e30, u_8.x);
    float _e38 = hash31_((i_23 + vec3(0.0, 0.0, 1.0)));
    float _e44 = hash31_((i_23 + vec3(1.0, 0.0, 1.0)));
    float c_18 = mix(_e38, _e44, u_8.x);
    float _e52 = hash31_((i_23 + vec3(0.0, 1.0, 1.0)));
    float _e58 = hash31_((i_23 + vec3(1.0, 1.0, 1.0)));
    float d_11 = mix(_e52, _e58, u_8.x);
    return mix(mix(a_16, b_19, u_8.y), mix(c_18, d_11, u_8.y), u_8.z);
}

float fbm3_(vec3 p_5) {
    vec3 q_10 = ((p_5 * 2.07) + vec3(5.1, 1.3, 7.7));
    vec3 r_7 = ((q_10 * 2.11) + vec3(2.9, 8.3, 4.1));
    float _e15 = vnoise3_(p_5);
    float _e18 = vnoise3_(q_10);
    float _e22 = vnoise3_(r_7);
    return (((0.55 * _e15) + (0.3 * _e18)) + (0.15 * _e22));
}

uint pcg(uint x) {
    uint s_6 = ((x * 747796405u) + 2891336453u);
    uint w_6 = (((s_6 >> ((s_6 >> 28u) + 4u)) ^ s_6) * 277803737u);
    return ((w_6 >> 22u) ^ w_6);
}

float fh21_(vec2 p_6) {
    uvec2 q_11 = uvec2(ivec2(floor(p_6)));
    uint _e6 = pcg(q_11.y);
    uint _e8 = pcg((q_11.x ^ _e6));
    return (float(_e8) * 2.3283064e-10);
}

float fh31_(vec3 p_7) {
    uvec3 q_12 = uvec3(ivec3(floor(p_7)));
    uint _e7 = pcg(q_12.z);
    uint _e9 = pcg((q_12.y ^ _e7));
    uint _e11 = pcg((q_12.x ^ _e9));
    return (float(_e11) * 2.3283064e-10);
}

float fvnoise(vec2 p_8) {
    vec2 i_24 = floor(p_8);
    vec2 f_13 = fract(p_8);
    vec2 u_9 = ((f_13 * f_13) * (vec2(3.0) - (2.0 * f_13)));
    float _e10 = fh21_(i_24);
    float _e15 = fh21_((i_24 + vec2(1.0, 0.0)));
    float _e22 = fh21_((i_24 + vec2(0.0, 1.0)));
    float _e27 = fh21_((i_24 + vec2(1.0, 1.0)));
    return mix(mix(_e10, _e15, u_9.x), mix(_e22, _e27, u_9.x), u_9.y);
}

float ffbm(vec2 p_9) {
    float _e1 = fvnoise(p_9);
    float _e10 = fvnoise(((p_9 * 2.03) + vec2(17.3, 9.1)));
    float _e20 = fvnoise(((p_9 * 4.1) + vec2(3.1, 5.7)));
    return (((0.55 * _e1) + (0.3 * _e10)) + (0.15 * _e20));
}

float fvnoise3_(vec3 p_10) {
    vec3 i_25 = floor(p_10);
    vec3 f_14 = fract(p_10);
    vec3 u_10 = ((f_14 * f_14) * (vec3(3.0) - (2.0 * f_14)));
    float _e10 = fh31_(i_25);
    float _e16 = fh31_((i_25 + vec3(1.0, 0.0, 0.0)));
    float a_17 = mix(_e10, _e16, u_10.x);
    float _e24 = fh31_((i_25 + vec3(0.0, 1.0, 0.0)));
    float _e30 = fh31_((i_25 + vec3(1.0, 1.0, 0.0)));
    float b_20 = mix(_e24, _e30, u_10.x);
    float _e38 = fh31_((i_25 + vec3(0.0, 0.0, 1.0)));
    float _e44 = fh31_((i_25 + vec3(1.0, 0.0, 1.0)));
    float c_19 = mix(_e38, _e44, u_10.x);
    float _e52 = fh31_((i_25 + vec3(0.0, 1.0, 1.0)));
    float _e58 = fh31_((i_25 + vec3(1.0, 1.0, 1.0)));
    float d_12 = mix(_e52, _e58, u_10.x);
    return mix(mix(a_17, b_20, u_10.y), mix(c_19, d_12, u_10.y), u_10.z);
}

float ffbm3_(vec3 p_11) {
    float _e1 = fvnoise3_(p_11);
    float _e11 = fvnoise3_(((p_11 * 2.07) + vec3(5.1, 1.3, 7.7)));
    return ((0.62 * _e1) + (0.38 * _e11));
}

vec3 lava_ramp(float x_1) {
    vec3 c_4 = vec3(0.0);
    float h_3 = clamp(x_1, 0.0, 1.0);
    c_4 = mix(vec3(0.02, 0.0, 0.0), vec3(0.7, 0.05, 0.0), smoothstep(0.0, 0.3, h_3));
    vec3 _e15 = c_4;
    c_4 = mix(_e15, vec3(1.0, 0.38, 0.02), smoothstep(0.25, 0.55, h_3));
    vec3 _e24 = c_4;
    c_4 = mix(_e24, vec3(1.0, 0.85, 0.35), smoothstep(0.5, 0.8, h_3));
    vec3 _e33 = c_4;
    c_4 = mix(_e33, vec3(1.0, 1.0, 1.0), smoothstep(0.8, 1.0, h_3));
    vec3 _e42 = c_4;
    return _e42;
}

vec3 gold_ramp(float x_2) {
    vec3 c_5 = vec3(0.0);
    float h_4 = clamp(x_2, 0.0, 1.0);
    c_5 = mix(vec3(0.12, 0.05, 0.0), vec3(0.85, 0.45, 0.05), smoothstep(0.0, 0.3, h_4));
    vec3 _e15 = c_5;
    c_5 = mix(_e15, vec3(1.0, 0.82, 0.3), smoothstep(0.25, 0.6, h_4));
    vec3 _e24 = c_5;
    c_5 = mix(_e24, vec3(1.0, 0.98, 0.9), smoothstep(0.6, 1.0, h_4));
    vec3 _e33 = c_5;
    return _e33;
}

vec3 plasma_ramp(float x_3) {
    vec3 c_6 = vec3(0.0);
    float h_5 = clamp(x_3, 0.0, 1.0);
    c_6 = mix(vec3(0.0), vec3(0.35, 0.08, 0.6), smoothstep(0.05, 0.3, h_5));
    vec3 _e13 = c_6;
    c_6 = mix(_e13, vec3(0.3, 0.6, 2.2), smoothstep(0.25, 0.55, h_5));
    vec3 _e22 = c_6;
    c_6 = mix(_e22, vec3(1.2, 2.0, 3.0), smoothstep(0.5, 0.8, h_5));
    vec3 _e31 = c_6;
    c_6 = mix(_e31, vec3(4.0, 4.0, 4.2), smoothstep(0.8, 1.0, h_5));
    vec3 _e40 = c_6;
    return _e40;
}

float th_is(float i_2) {
    float _e1 = laser();
    return (1.0 - step(0.5, abs((_e1 - i_2))));
}

vec3 pick2_(vec3 a, vec3 b) {
    float _e3 = th_is(0.0);
    float _e6 = th_is(1.0);
    return ((a * _e3) + (b * _e6));
}

vec3 aces(vec3 x_4) {
    return clamp(((x_4 * ((2.51 * x_4) + vec3(0.03))) / ((x_4 * ((2.43 * x_4) + vec3(0.59))) + vec3(0.14))), vec3(0.0), vec3(1.0));
}

vec3 target_pos() {
    vec3 v_1 = vec3(0.0);
    float _e4 = target_x();
    v_1.x = _e4;
    float _e6 = target_y();
    v_1.y = _e6;
    float _e8 = target_z();
    v_1.z = _e8;
    vec3 _e9 = v_1;
    return _e9;
}

vec2 anchor_xz() {
    vec2 v_2 = vec2(0.0);
    float _e4 = anchor_x();
    v_2.x = _e4;
    float _e6 = anchor_z();
    v_2.y = _e6;
    vec2 _e7 = v_2;
    return _e7;
}

vec4 wing_dirs() {
    float _e0 = wing_a();
    float c_20 = cos(_e0);
    float s_7 = sin(_e0);
    return vec4(c_20, s_7, -(s_7), c_20);
}

float now() {
    float _e4 = _group_0_binding_4_fs.mod_params[0].w;
    float _e8 = _group_0_binding_4_fs.time.w;
    return (_e4 + (_e8 * 0.05));
}

vec3 camera_rest() {
    vec4 _e2 = _group_0_binding_4_fs.camera_rest;
    return _e2.xyz;
}

float phase_time() {
    float _e0 = now();
    return _e0;
}

vec3 project_rel(vec3 p_12) {
    mat4x4 _e3 = _group_0_binding_4_fs.projection;
    mat4x4 _e6 = _group_0_binding_4_fs.view;
    vec4 clip = (_e3 * (_e6 * vec4(p_12, 1.0)));
    vec2 ndc_1 = (clip.xy / vec2(max(abs(clip.w), 0.0001)));
    return vec3(((ndc_1.x * 0.5) + 0.5), (0.5 - (ndc_1.y * 0.5)), ((clip.w > 0.0) ? 1.0 : -1.0));
}

float bolt_disp(float len, float u, float seed, float tq) {
    float amp_2 = (len * 0.2);
    float _e10 = vnoise(vec2(((u * 4.0) + seed), tq));
    float n1_ = ((_e10 - 0.5) * 2.0);
    float _e23 = vnoise(vec2(((u * 13.0) + (seed * 3.1)), (tq * 1.7)));
    float n2_1 = ((_e23 - 0.5) * 2.0);
    float _e36 = vnoise(vec2(((u * 41.0) + (seed * 5.3)), (tq * 2.3)));
    float n3_ = ((_e36 - 0.5) * 2.0);
    return ((((n1_ * amp_2) + ((n2_1 * amp_2) * 0.38)) + ((n3_ * amp_2) * 0.12)) * smoothstep(0.0, 0.1, u));
}

vec3 bolt_line(vec2 p_13, vec2 a_1, vec2 b_1, float seed_1, float tq_1, float wid) {
    vec2 ab = (b_1 - a_1);
    float len_1 = max(length(ab), 0.0001);
    vec2 dir_1 = (ab / vec2(len_1));
    vec2 nrm = vec2(-(dir_1.y), dir_1.x);
    vec2 ap = (p_13 - a_1);
    float u_11 = clamp((dot(ap, dir_1) / len_1), 0.0, 1.0);
    float _e23 = bolt_disp(len_1, u_11, seed_1, tq_1);
    float off_2 = (dot(ap, nrm) - _e23);
    float along = (dot(ap, dir_1) - (u_11 * len_1));
    float d_13 = length(vec2(off_2, along));
    float w_7 = (wid * (1.0 - (0.75 * u_11)));
    float core_1 = exp(-(pow((d_13 / w_7), 2.0)));
    float g = (1.0 / (1.0 + pow((d_13 / (w_7 * 3.0)), 2.0)));
    return vec3(core_1, (g * g), u_11);
}

vec2 seg_soft(vec2 p_14, vec2 a_2, vec2 b_2, float w) {
    vec2 ab_1 = (b_2 - a_2);
    float l2_ = max(dot(ab_1, ab_1), 1e-8);
    float u_12 = clamp((dot((p_14 - a_2), ab_1) / l2_), 0.0, 1.0);
    float d_14 = length((p_14 - (a_2 + (ab_1 * u_12))));
    float ww = (w * (1.0 - (0.65 * u_12)));
    return vec2(exp(-(pow((d_14 / ww), 2.0))), (1.0 / (1.0 + pow((d_14 / (ww * 4.0)), 2.0))));
}

float tri_line(float r, float ang, float R, float w_1) {
    float a_18 = (ang - (floor(((ang / 2.0943952) + 0.5)) * 2.0943952));
    float d_15 = ((r * cos(a_18)) - (R * 0.5));
    return (exp(-(pow((d_15 / w_1), 2.0))) * (1.0 - smoothstep((R * 0.98), (R * 1.04), r)));
}

vec3 axis_hit(vec2 c_7, vec2 v2_, float vv, float cam_y, float rdy) {
    float t = 0.0;
    float d_1 = 0.0;
    t = length(c_7);
    d_1 = length(c_7);
    if ((vv > 1e-5)) {
        t = (dot(c_7, v2_) / vv);
        float _e13 = t;
        d_1 = length((c_7 - (v2_ * _e13)));
    }
    float _e17 = t;
    float _e18 = d_1;
    float _e19 = t;
    return vec3(_e17, _e18, (cam_y + (rdy * _e19)));
}

vec3 bh_sky(vec3 d_2, float seed_2) {
    vec3 q_13 = (d_2 * 140.0);
    vec3 f_15 = (fract(q_13) - vec3(0.5));
    float _e11 = fh31_((floor(q_13) + vec3(seed_2)));
    float star = ((step(0.975, _e11) * exp((-(dot(f_15, f_15)) * 40.0))) * (0.5 + (4.0 * fract((_e11 * 37.0)))));
    vec3 tint = mix(vec3(0.7, 0.8, 1.25), vec3(1.25, 0.9, 0.7), fract((_e11 * 91.0)));
    float _e46 = ffbm3_(((d_2 * 2.6) + vec3((seed_2 * 0.01))));
    float _e54 = ffbm3_(((d_2 * 6.0) - vec3(2.0, 0.0, 1.0)));
    vec3 haze_2 = ((vec3(0.1, 0.02, 0.17) * smoothstep(0.4, 0.85, _e46)) + (vec3(0.02, 0.04, 0.13) * smoothstep(0.5, 0.9, _e54)));
    return ((tint * star) + haze_2);
}

vec3 disk_ramp(float x_5) {
    vec3 c_8 = vec3(0.0);
    float h_6 = clamp(x_5, 0.0, 1.0);
    c_8 = mix(vec3(0.0), vec3(0.7, 0.07, 0.02), smoothstep(0.0, 0.25, h_6));
    vec3 _e13 = c_8;
    c_8 = mix(_e13, vec3(2.4, 0.75, 0.12), smoothstep(0.2, 0.5, h_6));
    vec3 _e22 = c_8;
    c_8 = mix(_e22, vec3(3.4, 2.5, 1.35), smoothstep(0.45, 0.75, h_6));
    vec3 _e31 = c_8;
    c_8 = mix(_e31, vec3(3.2, 3.6, 5.0), smoothstep(0.75, 1.0, h_6));
    vec3 _e40 = c_8;
    return _e40;
}

vec3 bh_scene(vec2 uvs, vec3 dir, float seed_3, float sky_env, float dim) {
    vec4 _e8 = orbitalSceneLod(_group_0_binding_0_fs, vec2(uvs), 0.0);
    vec3 _e10 = srgb_to_linear(_e8.xyz);
    vec3 c_21 = (_e10 * dim);
    float _e12 = depth_at(uvs);
    bool _e13 = is_sky(_e12);
    if (_e13) {
        vec3 _e14 = bh_sky(dir, seed_3);
        return mix(c_21, _e14, (sky_env * 0.94));
    }
    return c_21;
}

float debris_angle(float fi, float seed_4) {
    return (fract(((fi * 0.381966) + (seed_4 * 0.1137))) * TAU);
}

float debris_r0_(float fi_1, float seed_5) {
    return (35.0 + (15.0 * fract(((fi_1 * 0.618034) + (seed_5 * 0.1234)))));
}

float debris_t(float fi_2) {
    return ((0.4 + ((6.0 * fi_2) / 160.0)) + (0.3 * fract((fi_2 * 0.7548777))));
}

bool debris_big(float fi_3, float seed_6) {
    return (fract(((fi_3 * 0.2763932) + (seed_6 * 0.0517))) > 0.78);
}

vec3 rot_axis(vec3 v_3, vec3 a_3, float ang_1) {
    float c_22 = cos(ang_1);
    float s_8 = sin(ang_1);
    return (((v_3 * c_22) + (cross(a_3, v_3) * s_8)) + ((a_3 * dot(a_3, v_3)) * (1.0 - c_22)));
}

float bh_fall(float r0_, float u_1) {
    return (r0_ * pow(max((1.0 - (u_1 * u_1)), 0.0), 0.6667));
}

float bh_tide(float r0_1, float l0_, float r_1, float u_2, float lag) {
    float _e7 = bh_fall((r0_1 + l0_), (u_2 / lag));
    return clamp(((_e7 - r_1) / l0_), 1.0, 6.0);
}

float bh_tide_max(float r0_2, float l0_1, float r_2, float u_3, float lag_1) {
    float rt = ((((r0_2 + l0_1) / r0_2) * r_2) * (1.0 + ((((1.3333 * u_3) * u_3) * (1.0 - (1.0 / lag_1))) / max((1.0 - (u_3 * u_3)), 0.0001))));
    return ((u_3 > 0.97) ? 6.0 : clamp(((rt - r_2) / l0_1), 1.0, 6.0));
}

vec3 bh_redshift(float r_3, float rs) {
    float z = sqrt(clamp((1.0 - (rs / max(r_3, 0.001))), 0.0, 1.0));
    return vec3(pow(z, 0.7), pow(z, 1.6), pow(z, 2.6));
}

vec4 bh_chunk(vec3 c_9, vec3 rd, vec3 u_4, float k, float hs, vec3 ax, float ang_2, vec3 H, float rs_1) {
    bool local_2 = false;
    bool local_3 = false;
    float sk = sqrt(k);
    vec3 ro = -(c_9);
    vec3 ro_s = (((ro - (u_4 * dot(u_4, ro))) * sk) + ((u_4 * dot(u_4, ro)) / vec3(k)));
    vec3 rd_s = (((rd - (u_4 * dot(u_4, rd))) * sk) + ((u_4 * dot(u_4, rd)) / vec3(k)));
    vec3 _e30 = rot_axis(ro_s, ax, -(ang_2));
    vec3 ro_l = (_e30 / vec3(hs));
    vec3 _e34 = rot_axis(rd_s, ax, -(ang_2));
    vec3 rd_l = (_e34 / vec3(hs));
    vec3 inv = (vec3(1.0) / mix(rd_l, vec3(1e-6), lessThan(abs(rd_l), vec3(1e-6))));
    vec3 ta_1 = ((vec3(-1.0) - ro_l) * inv);
    vec3 tb = ((vec3(1.0) - ro_l) * inv);
    vec3 tlo = min(ta_1, tb);
    vec3 thi = max(ta_1, tb);
    float tn = max(max(tlo.x, tlo.y), tlo.z);
    float tf = min(min(thi.x, thi.y), thi.z);
    if (!((tf < tn))) {
        local_2 = (tn < 0.0);
    } else {
        local_2 = true;
    }
    bool _e74 = local_2;
    if (!(_e74)) {
        local_3 = (length(((rd * tn) - H)) < rs_1);
    } else {
        local_3 = true;
    }
    bool _e83 = local_3;
    if (_e83) {
        return vec4(-1.0);
    }
    return vec4(tn, (ro_l + (rd_l * tn)));
}

vec3 bh_chunk_n(vec3 lp, vec3 u_5, float k_1, vec3 ax_1, float ang_3) {
    vec3 nl = vec3(0.0);
    bool local_4 = false;
    vec3 al = abs(lp);
    nl = vec3(0.0, sign(lp.y), 0.0);
    if ((al.x >= al.y)) {
        local_4 = (al.x >= al.z);
    } else {
        local_4 = false;
    }
    bool _e21 = local_4;
    if (_e21) {
        nl = vec3(sign(lp.x), 0.0, 0.0);
    } else {
        if ((al.z >= al.y)) {
            nl = vec3(0.0, 0.0, sign(lp.z));
        }
    }
    vec3 _e35 = nl;
    vec3 _e36 = rot_axis(_e35, ax_1, ang_3);
    return normalize((((_e36 - (u_5 * dot(u_5, _e36))) * sqrt(k_1)) + ((u_5 * dot(u_5, _e36)) / vec3(k_1))));
}

Piece debris_piece(int i_3, float ft, float seed_7, vec3 cam, vec3 tgt, vec3 H_1, vec3 n, float rs_2) {
    Piece pc = Piece(vec3(0.0), vec3(0.0), 0.0, 0.0, 0.0, vec4(0.0), 0.0);
    vec3 c_10 = vec3(0.0);
    float alive = 0.0;
    bool local_5 = false;
    float stretch = 0.0;
    bool local_6 = false;
    bool local_7 = false;
    pc.alive = 0.0;
    pc.k = 1.0;
    pc.glow = 0.0;
    pc.u = vec3(0.0, 1.0, 0.0);
    pc.c = vec3(0.0);
    float fi_9 = float(i_3);
    float _e24 = debris_t(fi_9);
    float s_9 = (min(ft, BH_END) - _e24);
    if ((s_9 <= 0.0)) {
        Piece _e30 = pc;
        return _e30;
    }
    float _e31 = debris_angle(fi_9, seed_7);
    float _e32 = debris_r0_(fi_9, seed_7);
    bool _e33 = debris_big(fi_9, seed_7);
    float _e37 = fh21_(vec2(fi_9, (seed_7 + 5.0)));
    float _e41 = fh21_(vec2(fi_9, (seed_7 + 9.0)));
    float T_in = (2.6 + (1.4 * _e41));
    bool flung = (_e37 < 0.28);
    float u_f = (0.5 + (0.2 * _e41));
    float ub = (s_9 / T_in);
    float l0_2 = (_e33 ? 2.0 : 1.0);
    float lag_2 = (((_e32 + l0_2) / _e32) * sqrt(((_e32 + l0_2) / _e32)));
    float u_13 = min(ub, (flung ? u_f : lag_2));
    vec3 E1_ = normalize((vec3(1.0, 0.0, 0.0) - (n * n.x)));
    vec3 E2_ = normalize(((vec3(0.0, 0.0, 1.0) - (n * n.z)) - (E1_ * dot(vec3(0.0, 0.0, 1.0), E1_))));
    float rsn = max(rs_2, 0.6);
    float _e89 = bh_fall(_e32, u_13);
    float th = (_e31 - (((3.0 + (3.0 * _e37)) * u_13) * u_13));
    float lift = smoothstep(0.0, 0.45, u_13);
    vec2 src = (floor((tgt.xz + (vec2(cos(_e31), sin(_e31)) * _e32))) + (_e33 ? vec2(0.0) : vec2(0.5)));
    float _e113 = block_y();
    float gy = (_e113 + (_e33 ? 0.0 : 0.5));
    vec3 ground = (vec3(src.x, gy, src.y) - cam);
    vec3 ground_r = (vec3((tgt.x - cam.x), (gy - cam.y), (tgt.z - cam.z)) + (vec3(cos(th), 0.0, sin(th)) * _e89));
    vec3 gp = mix(ground, ground_r, smoothstep(0.0, 0.15, u_13));
    vec3 dp = (H_1 + (((E1_ * cos(th)) + (E2_ * sin(th))) * _e89));
    c_10 = (mix(gp, dp, lift) + vec3(0.0, (sin((lift * 3.14159)) * 7.0), 0.0));
    alive = smoothstep(0.0, 0.05, s_9);
    float _e163 = bh_tide_max(_e32, l0_2, _e89, u_13, lag_2);
    if (!(!(flung))) {
        local_5 = (ub < u_f);
    } else {
        local_5 = true;
    }
    bool _e171 = local_5;
    stretch = (_e171 ? -(_e163) : 1.0);
    if (flung) {
        local_6 = (ub > u_f);
    } else {
        local_6 = false;
    }
    bool _e179 = local_6;
    if (_e179) {
        float dt = ((ub - u_f) * T_in);
        vec3 tdir = ((E1_ * sin(th)) - (E2_ * cos(th)));
        vec3 _e187 = c_10;
        c_10 = (_e187 + (((tdir * 65.0) + (n * 16.0)) * dt));
        float _e195 = alive;
        alive = (_e195 * (1.0 - smoothstep(2.5, 4.0, dt)));
        stretch = 1.0;
    } else {
        if (!(flung)) {
            float _e204 = alive;
            alive = (_e204 * (1.0 - step(lag_2, ub)));
        }
    }
    if ((ft > BH_END)) {
        float ef = (ft - BH_END);
        vec3 _e213 = c_10;
        vec3 _e214 = c_10;
        c_10 = (_e213 + ((normalize((_e214 - H_1)) * ef) * 70.0));
        float _e221 = alive;
        alive = (_e221 * (1.0 - smoothstep(1.0, 2.5, ef)));
        stretch = 1.0;
    }
    vec3 _e230 = c_10;
    pc.u = normalize(((_e230 - H_1) + vec3(0.0001)));
    vec3 _e237 = c_10;
    pc.c = _e237;
    float _e239 = stretch;
    pc.k = _e239;
    pc.tide = vec4(_e32, l0_2, u_13, lag_2);
    pc.r = _e89;
    if (flung) {
        local_7 = (ub > u_f);
    } else {
        local_7 = false;
    }
    bool _e253 = local_7;
    pc.glow = ((_e253 ? 0.0 : smoothstep((rsn * 4.0), (rsn * 1.2), _e89)) * float((ft <= BH_END)));
    float _e261 = alive;
    pc.alive = _e261;
    Piece _e262 = pc;
    return _e262;
}

vec3 debris_tex(int kind, vec2 px, bool top, float side_y, float seed_8) {
    bool local_8 = false;
    float _e12 = fh21_((px + vec2((seed_8 * 3.1), (float(kind) * 17.0))));
    float _e18 = fh21_(((px * 1.7) + vec2(5.0, seed_8)));
    switch(kind) {
        case 0: {
            if (!(top)) {
                local_8 = (side_y > 0.8);
            } else {
                local_8 = true;
            }
            bool _e25 = local_8;
            if (_e25) {
                return (vec3(0.33, 0.55, 0.2) * (0.75 + (0.45 * _e12)));
            }
            return (vec3(0.52, 0.36, 0.24) * (0.75 + (0.45 * _e12)));
        }
        case 1: {
            return (vec3(0.52, 0.36, 0.24) * (0.75 + (0.45 * _e12)));
        }
        case 2: {
            return ((vec3(0.5, 0.5, 0.5) * (0.78 + (0.35 * _e12))) * (0.9 + (0.1 * _e18)));
        }
        case 3: {
            return (vec3(0.27, 0.27, 0.3) * (0.75 + (0.4 * _e12)));
        }
        case 4: {
            if (top) {
                float ring = fract((length((px - vec2(7.5))) * 0.35));
                return (mix(vec3(0.68, 0.55, 0.34), vec3(0.5, 0.38, 0.22), step(0.5, ring)) * (0.9 + (0.2 * _e12)));
            }
            float _e105 = hash21_(vec2(px.x, seed_8));
            return ((vec3(0.4, 0.31, 0.19) * (0.7 + (0.5 * _e105))) * (0.9 + (0.2 * _e12)));
        }
        default: {
            return ((vec3(0.2, 0.42, 0.13) * (0.5 + (0.8 * _e12))) * (0.6 + (0.4 * step(0.25, _e18))));
        }
    }
}

BhLens bh_lens(vec3 H_2, float rs_l, vec3 rd_1, vec2 uv2_, float scene_len, bool sky, vec3 n_1, vec3 e1_, vec3 e2_, float disk_env, float hot, float seed_9, float time, float sky_env_1, float dim_1) {
    BhLens L = BhLens(false, false, false, vec3(0.0), 0.0, vec3(0.0), 0.0, vec3(0.0), vec3(0.0), 0.0);
    bool local_9 = false;
    bool local_10 = false;
    vec3 pp = vec3(0.0);
    vec3 v_4 = vec3(0.0);
    float travel = 0.0;
    float trans = 1.0;
    vec3 acc = vec3(0.0);
    bool captured = false;
    bool hit = false;
    float rmin = 1000000000.0;
    int i_4 = 0;
    bool local_11 = false;
    bool local_12 = false;
    bool local_13 = false;
    bool local_14 = false;
    vec3 bent = vec3(0.0);
    vec3 far = vec3(0.0);
    bool local_15 = false;
    bool local_16 = false;
    bool local_17 = false;
    L.on = false;
    L.captured = false;
    L.hit = false;
    L.bent = vec3(0.0);
    L.trans = 1.0;
    L.acc = vec3(0.0);
    L.rmin = 1000000000.0;
    L.p = vec3(0.0);
    L.v = rd_1;
    L.w = 0.0;
    float infl = (LENS_R * rs_l);
    float tc = dot(H_2, rd_1);
    float b_21 = length((H_2 - (rd_1 * tc)));
    float t0_5 = max((tc - infl), 0.0);
    if ((b_21 < infl)) {
        local_9 = ((tc + infl) > 0.0);
    } else {
        local_9 = false;
    }
    bool _e54 = local_9;
    if (_e54) {
        local_10 = (scene_len > t0_5);
    } else {
        local_10 = false;
    }
    bool _e59 = local_10;
    if (_e59) {
        L.on = true;
        pp = (((rd_1 * t0_5) - H_2) / vec3(rs_l));
        v_4 = rd_1;
        travel = t0_5;
        vec3 _e69 = pp;
        vec3 _e70 = v_4;
        vec3 hv = cross(_e69, _e70);
        float h2_2 = dot(hv, hv);
        bool loop_init = true;
        while(true) {
            if (!loop_init) {
                int _e281 = i_4;
                i_4 = (_e281 + 1);
            }
            loop_init = false;
            int _e86 = i_4;
            if ((_e86 < 96)) {
            } else {
                break;
            }
            {
                vec3 _e89 = pp;
                float r_8 = length(_e89);
                float _e91 = rmin;
                rmin = min(_e91, r_8);
                if ((r_8 < 1.0)) {
                    captured = true;
                    break;
                }
                if ((r_8 > 12.5)) {
                    vec3 _e100 = pp;
                    vec3 _e101 = v_4;
                    local_11 = (dot(_e100, _e101) > 0.0);
                } else {
                    local_11 = false;
                }
                bool _e106 = local_11;
                if (_e106) {
                    break;
                }
                float dt_1 = clamp(((r_8 - 0.9) * 0.16), 0.03, 1.5);
                vec3 prev = pp;
                float r2_ = (r_8 * r_8);
                vec3 _e116 = v_4;
                vec3 _e119 = pp;
                v_4 = normalize((_e116 - ((((1.5 * h2_2) * _e119) / vec3(((r2_ * r2_) * r_8))) * dt_1)));
                vec3 _e128 = pp;
                vec3 _e129 = v_4;
                pp = (_e128 + (_e129 * dt_1));
                float _e132 = travel;
                travel = (_e132 + (dt_1 * rs_l));
                if (!(sky)) {
                    float _e138 = travel;
                    local_12 = (_e138 > scene_len);
                } else {
                    local_12 = false;
                }
                bool _e141 = local_12;
                if (_e141) {
                    hit = true;
                    break;
                }
                float s0_ = dot(prev, n_1);
                vec3 _e144 = pp;
                float s1_ = dot(_e144, n_1);
                if ((disk_env > 0.001)) {
                    local_13 = ((s0_ * s1_) < 0.0);
                } else {
                    local_13 = false;
                }
                bool _e154 = local_13;
                if (_e154) {
                    vec3 _e155 = pp;
                    vec3 x_9 = mix(prev, _e155, (s0_ / (s0_ - s1_)));
                    float dr = length(x_9);
                    if ((dr > 2.34)) {
                        local_14 = (dr < DISK_OUT);
                    } else {
                        local_14 = false;
                    }
                    bool _e167 = local_14;
                    if (_e167) {
                        vec2 dx = vec2(dot(x_9, e1_), dot(x_9, e2_));
                        float rot = ((-(time) * 5.5) / pow(dr, 1.5));
                        vec2 q_14 = vec2(((dx.x * cos(rot)) - (dx.y * sin(rot))), ((dx.x * sin(rot)) + (dx.y * cos(rot))));
                        float _e197 = fbm(((q_14 * 0.9) + vec2(seed_9, 3.0)));
                        float bands = (0.55 + (0.45 * sin(((dr * 7.0) + (_e197 * 7.0)))));
                        float dens = clamp((bands * (0.35 + (1.1 * _e197))), 0.0, 1.0);
                        float edge = (smoothstep(2.34, 2.9899998, dr) * (1.0 - smoothstep(4.9500003, DISK_OUT, dr)));
                        vec3 tdir_1 = normalize(cross(n_1, x_9));
                        float beta = (0.62 * sqrt((DISK_IN / dr)));
                        vec3 _e234 = v_4;
                        float g_1 = (sqrt((1.0 - (beta * beta))) / (1.0 - (beta * dot(tdir_1, -(_e234)))));
                        float temp = ((((pow((DISK_IN / dr), 0.85) * (0.7 + (0.4 * _e197))) * g_1) * 0.95) * hot);
                        float a_d = (clamp(((dens * edge) * 1.1), 0.0, 1.0) * disk_env);
                        vec3 _e259 = acc;
                        float _e260 = trans;
                        vec3 _e262 = disk_ramp(temp);
                        acc = (_e259 + ((((_e260 * a_d) * _e262) * min(((g_1 * g_1) * g_1), 4.0)) * 1.6));
                        float _e272 = trans;
                        trans = (_e272 * (1.0 - (a_d * 0.92)));
                    }
                }
                float _e278 = trans;
                if ((_e278 < 0.02)) {
                    break;
                }
            }
        }
        float _e286 = rmin;
        float w_8 = (1.0 - smoothstep(4.2, 11.4, _e286));
        bool _e293 = captured;
        if (!(_e293)) {
            vec3 _e295 = v_4;
            vec3 dir_b = normalize(mix(rd_1, _e295, w_8));
            vec3 _e298 = pp;
            vec3 _e301 = v_4;
            far = ((H_2 + (_e298 * rs_l)) + (_e301 * 4000.0));
            bool _e306 = hit;
            if (_e306) {
                vec3 _e307 = pp;
                far = (H_2 + (_e307 * rs_l));
            }
            vec3 _e310 = far;
            vec3 _e311 = project_rel(_e310);
            vec2 uvb = mix(uv2_, _e311.xy, w_8);
            if ((_e311.z > 0.0)) {
                local_15 = all(greaterThan(uvb, vec2(0.001)));
            } else {
                local_15 = false;
            }
            bool _e324 = local_15;
            if (_e324) {
                local_16 = all(lessThan(uvb, vec2(0.999)));
            } else {
                local_16 = false;
            }
            bool on = local_16;
            if (!(on)) {
                local_17 = (w_8 < 0.01);
            } else {
                local_17 = true;
            }
            bool _e339 = local_17;
            if (_e339) {
                vec3 _e345 = bh_scene(clamp(uvb, vec2(0.001), vec2(0.999)), dir_b, seed_9, sky_env_1, dim_1);
                bent = _e345;
            } else {
                if ((dir_b.y > -0.03)) {
                    vec3 _e349 = bh_sky(dir_b, seed_9);
                    bent = ((_e349 * sky_env_1) + (vec3(0.03, 0.025, 0.04) * (1.0 - sky_env_1)));
                } else {
                    bent = (vec3(0.02, 0.016, 0.022) * dim_1);
                }
            }
        }
        bool _e365 = captured;
        L.captured = _e365;
        bool _e367 = hit;
        L.hit = _e367;
        vec3 _e369 = bent;
        L.bent = _e369;
        float _e371 = trans;
        L.trans = _e371;
        vec3 _e373 = acc;
        L.acc = _e373;
        float _e375 = rmin;
        L.rmin = _e375;
        vec3 _e377 = pp;
        L.p = (H_2 + (_e377 * rs_l));
        vec3 _e381 = v_4;
        L.v = _e381;
        L.w = w_8;
    }
    BhLens _e383 = L;
    return _e383;
}

uvec3 pcg3d(uvec3 v0_) {
    uvec3 v_5 = uvec3(0u);
    v_5 = ((v0_ * 1664525u) + uvec3(1013904223u));
    uint _e9 = v_5.x;
    uint _e11 = v_5.y;
    uint _e13 = v_5.z;
    v_5.x = (_e9 + (_e11 * _e13));
    uint _e18 = v_5.y;
    uint _e20 = v_5.z;
    uint _e22 = v_5.x;
    v_5.y = (_e18 + (_e20 * _e22));
    uint _e27 = v_5.z;
    uint _e29 = v_5.x;
    uint _e31 = v_5.y;
    v_5.z = (_e27 + (_e29 * _e31));
    uvec3 _e34 = v_5;
    uvec3 _e35 = v_5;
    v_5 = (_e34 ^ (_e35 >> uvec3(16u)));
    uint _e42 = v_5.x;
    uint _e44 = v_5.y;
    uint _e46 = v_5.z;
    v_5.x = (_e42 + (_e44 * _e46));
    uint _e51 = v_5.y;
    uint _e53 = v_5.z;
    uint _e55 = v_5.x;
    v_5.y = (_e51 + (_e53 * _e55));
    uint _e60 = v_5.z;
    uint _e62 = v_5.x;
    uint _e64 = v_5.y;
    v_5.z = (_e60 + (_e62 * _e64));
    uvec3 _e67 = v_5;
    return _e67;
}

vec3 grad3_(vec3 i_5) {
    uvec3 _e3 = pcg3d(uvec3(ivec3(i_5)));
    return ((vec3(_e3) * 4.656613e-10) - vec3(1.0));
}

float gnoise3_(vec3 p_15) {
    vec3 i_26 = floor(p_15);
    vec3 f_16 = (p_15 - i_26);
    vec3 u_14 = (((f_16 * f_16) * f_16) * ((f_16 * ((f_16 * 6.0) - vec3(15.0))) + vec3(10.0)));
    vec3 _e15 = grad3_(i_26);
    float n000_ = dot(_e15, f_16);
    vec3 _e22 = grad3_((i_26 + vec3(1.0, 0.0, 0.0)));
    float n100_ = dot(_e22, (f_16 - vec3(1.0, 0.0, 0.0)));
    vec3 _e34 = grad3_((i_26 + vec3(0.0, 1.0, 0.0)));
    float n010_ = dot(_e34, (f_16 - vec3(0.0, 1.0, 0.0)));
    vec3 _e46 = grad3_((i_26 + vec3(1.0, 1.0, 0.0)));
    float n110_ = dot(_e46, (f_16 - vec3(1.0, 1.0, 0.0)));
    vec3 _e58 = grad3_((i_26 + vec3(0.0, 0.0, 1.0)));
    float n001_ = dot(_e58, (f_16 - vec3(0.0, 0.0, 1.0)));
    vec3 _e70 = grad3_((i_26 + vec3(1.0, 0.0, 1.0)));
    float n101_ = dot(_e70, (f_16 - vec3(1.0, 0.0, 1.0)));
    vec3 _e82 = grad3_((i_26 + vec3(0.0, 1.0, 1.0)));
    float n011_ = dot(_e82, (f_16 - vec3(0.0, 1.0, 1.0)));
    vec3 _e94 = grad3_((i_26 + vec3(1.0, 1.0, 1.0)));
    float n111_ = dot(_e94, (f_16 - vec3(1.0, 1.0, 1.0)));
    float x0_ = mix(mix(n000_, n100_, u_14.x), mix(n010_, n110_, u_14.x), u_14.y);
    float x1_ = mix(mix(n001_, n101_, u_14.x), mix(n011_, n111_, u_14.x), u_14.y);
    return ((mix(x0_, x1_, u_14.z) * 0.75) + 0.5);
}

float gfbm3_(vec3 p_16, int octaves) {
    vec3 q_1 = vec3(0.0);
    float a_4 = 0.5;
    float s = 0.0;
    float w_2 = 0.0;
    int o = 0;
    mat3x3 m_2 = mat3x3(vec3(0.0, 0.8, 0.6), vec3(-0.8, 0.36, -0.48), vec3(-0.6, -0.48, 0.64));
    q_1 = p_16;
    bool loop_init_1 = true;
    while(true) {
        if (!loop_init_1) {
            int _e47 = o;
            o = (_e47 + 1);
        }
        loop_init_1 = false;
        int _e24 = o;
        if ((_e24 < octaves)) {
        } else {
            break;
        }
        {
            float _e26 = s;
            float _e27 = a_4;
            vec3 _e28 = q_1;
            float _e29 = gnoise3_(_e28);
            s = (_e26 + (_e27 * _e29));
            float _e32 = w_2;
            float _e33 = a_4;
            w_2 = (_e32 + _e33);
            vec3 _e35 = q_1;
            q_1 = (((m_2 * _e35) * 2.03) + vec3(1.7, 9.2, 5.3));
            float _e44 = a_4;
            a_4 = (_e44 * 0.5);
        }
    }
    float _e50 = s;
    float _e51 = w_2;
    return (_e50 / _e51);
}

vec2 grad2_(vec2 i_6) {
    uvec3 _e5 = pcg3d(uvec3(ivec3(ivec2(i_6), 7)));
    return ((vec2(_e5.xy) * 4.656613e-10) - vec2(1.0));
}

float gnoise2_(vec2 p_17) {
    vec2 i_27 = floor(p_17);
    vec2 f_17 = (p_17 - i_27);
    vec2 u_15 = (((f_17 * f_17) * f_17) * ((f_17 * ((f_17 * 6.0) - vec2(15.0))) + vec2(10.0)));
    vec2 _e15 = grad2_(i_27);
    float a_19 = dot(_e15, f_17);
    vec2 _e21 = grad2_((i_27 + vec2(1.0, 0.0)));
    float b_22 = dot(_e21, (f_17 - vec2(1.0, 0.0)));
    vec2 _e31 = grad2_((i_27 + vec2(0.0, 1.0)));
    float c_23 = dot(_e31, (f_17 - vec2(0.0, 1.0)));
    vec2 _e41 = grad2_((i_27 + vec2(1.0, 1.0)));
    float d_16 = dot(_e41, (f_17 - vec2(1.0, 1.0)));
    return ((mix(mix(a_19, b_22, u_15.x), mix(c_23, d_16, u_15.x), u_15.y) * 0.9) + 0.5);
}

float gfbm2_(vec2 p_18) {
    mat2x2 m_3 = mat2x2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
    vec2 q1_1 = (((m_3 * p_18) * 2.03) + vec2(1.7, 9.2));
    vec2 q2_1 = (((m_3 * q1_1) * 2.01) + vec2(5.3, 2.8));
    float _e22 = gnoise2_(p_18);
    float _e25 = gnoise2_(q1_1);
    float _e29 = gnoise2_(q2_1);
    return ((((0.5 * _e22) + (0.25 * _e25)) + (0.125 * _e29)) / 0.875);
}

float ign(vec2 px_1) {
    return fract((52.982918 * fract(dot(px_1, vec2(0.06711056, 0.00583715)))));
}

float mh(uint i_7, uint seed_10, uint k_2) {
    uint _e3 = pcg(k_2);
    uint _e5 = pcg((seed_10 ^ _e3));
    uint _e7 = pcg((i_7 ^ _e5));
    return (float(_e7) * 2.3283064e-10);
}

vec3 met_where(float fi_4, float seed_11) {
    uint i_28 = uint(fi_4);
    uint s_10 = uint(seed_11);
    float _e5 = mh(i_28, s_10, 5u);
    if ((_e5 < 0.33)) {
        float _e10 = mh(i_28, s_10, 6u);
        uint c_24 = (100u + min(uint((_e10 * 6.0)), 5u));
        float _e18 = mh(c_24, s_10, 1u);
        float ca = (_e18 * TAU);
        float _e23 = mh(c_24, s_10, 2u);
        float cr = (24.0 + (90.0 * sqrt(_e23)));
        float _e29 = mh(i_28, s_10, 7u);
        float oa = (_e29 * TAU);
        float _e33 = mh(i_28, s_10, 8u);
        float orr = (3.0 + (11.0 * _e33));
        vec2 pos = ((vec2(cos(ca), sin(ca)) * cr) + (vec2(cos(oa), sin(oa)) * orr));
        float _e48 = mh(c_24, s_10, 3u);
        float _e54 = mh(i_28, s_10, 9u);
        return vec3(pos, ((3.0 + (8.5 * _e48)) + (1.4 * _e54)));
    }
    float _e60 = mh(i_28, s_10, 1u);
    float a_20 = (_e60 * TAU);
    float _e65 = mh(i_28, s_10, 2u);
    float r_9 = (14.0 + (106.0 * sqrt(_e65)));
    float _e75 = mh(i_28, s_10, 3u);
    return vec3((cos(a_20) * r_9), (sin(a_20) * r_9), (2.5 + (9.5 * _e75)));
}

float met_t(float fi_5, float seed_12) {
    vec3 _e2 = met_where(fi_5, seed_12);
    return _e2.z;
}

float met_path(float tau) {
    return ((MET_V * tau) + ((MET_A * tau) * tau));
}

float met_when(float l) {
    return ((sqrt((22500.0 + (180.0 * l))) - MET_V) / 90.0);
}

vec2 met_off(float fi_6, float seed_13) {
    vec3 _e2 = met_where(fi_6, seed_13);
    return _e2.xy;
}

int met_class(float fi_7, float seed_14) {
    float _e5 = mh(uint(fi_7), uint(seed_14), 4u);
    return ((_e5 < 0.6) ? 0 : ((_e5 < 0.87) ? 1 : 2));
}

vec3 met_dir(float fi_8, float seed_15, float elev, float spread) {
    float _e11 = fh21_(vec2(fi_8, 31.0));
    float phi = ((fract((seed_15 * 0.0911)) * TAU) + (((_e11 - 0.5) * 0.45) * spread));
    float _e20 = fh21_(vec2(fi_8, 37.0));
    float e_5 = (elev + (((_e20 - 0.5) * 0.3) * spread));
    return vec3((cos(e_5) * cos(phi)), sin(e_5), (cos(e_5) * sin(phi)));
}

vec3 ray_seg(vec3 rd_2, vec3 a_5, vec3 b_3) {
    float s_1 = 0.0;
    vec3 ab_2 = (b_3 - a_5);
    float l2_1 = max(dot(ab_2, ab_2), 1e-6);
    float rab = dot(rd_2, ab_2);
    float den_2 = (l2_1 - (rab * rab));
    s_1 = clamp(((den_2 > 1e-6) ? (((rab * dot(rd_2, a_5)) - dot(a_5, ab_2)) / den_2) : 0.0), 0.0, 1.0);
    float _e23 = s_1;
    float t_7 = max(dot(rd_2, (a_5 + (ab_2 * _e23))), 0.0);
    s_1 = clamp((dot(((rd_2 * t_7) - a_5), ab_2) / l2_1), 0.0, 1.0);
    float _e37 = s_1;
    float _e42 = s_1;
    return vec3(length(((rd_2 * t_7) - (a_5 + (ab_2 * _e37)))), t_7, _e42);
}

float ms_sweep(float t_1) {
    float s_11 = clamp(((t_1 - MS_SWEEP0_) / 9.0), 0.0, 1.0);
    return ((s_11 * s_11) * (3.0 - (2.0 * s_11)));
}

float ms_when(float u_6) {
    return (MS_SWEEP0_ + (9.0 * (0.5 - sin((asin((1.0 - (2.0 * clamp(u_6, 0.0, 1.0)))) / 3.0)))));
}

vec2 ms_axis() {
    float _e0 = wing_a();
    return -(vec2(cos(_e0), sin(_e0)));
}

float ms_stop(int style) {
    return ((style == 0) ? MS_SNAP : ((style == 1) ? MS_IN : MS_WARP));
}

MsFrame ms_frame(MsFrame base, float t_2, int mode, int style_1) {
    MsFrame f = MsFrame(vec2(0.0), vec2(0.0), vec2(0.0), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    float far_1 = 0.0;
    f = base;
    bool up_2 = (mode == 4);
    float td = (t_2 - MS_LEAVE);
    if ((td > 0.0)) {
        float u_16 = (td / MS_OUT);
        float lead = (((MS_FAR * u_16) * u_16) * u_16);
        float lag_3 = (MS_FAR * pow(u_16, 4.5));
        if (up_2) {
            float _e23 = f.y0_;
            f.y0_ = (_e23 + lag_3);
            f.sy = (1.0 + ((lead - lag_3) / MS_TOP));
        } else {
            f.shift = lag_3;
            f.px = -560.0;
            f.sx = (1.0 + ((lead - lag_3) / 1120.0));
        }
        MsFrame _e40 = f;
        return _e40;
    }
    float ta_2 = max((t_2 - MS_ARRIVE), 0.0);
    far_1 = (MS_COAST * exp((-(ta_2) / 1.3)));
    if ((style_1 == 2)) {
        float s_12 = (1.0 + (70.0 * exp((-(ta_2) * 13.0))));
        if (up_2) {
            f.sy = s_12;
        } else {
            f.sx = s_12;
            f.px = MS_HL;
            f.sz = (1.0 / (1.0 + ((s_12 - 1.0) * 0.3)));
        }
    } else {
        if ((style_1 == 1)) {
            float u_17 = clamp((ta_2 / MS_IN), 0.0, 1.0);
            float _e80 = far_1;
            far_1 = (_e80 + (MS_FAR * pow((1.0 - u_17), 4.0)));
            float s_13 = max((1.0 - pow((1.0 - u_17), 2.2)), 0.002);
            f.sx = s_13;
            f.sz = s_13;
            f.sy = s_13;
        } else {
            float _e99 = far_1;
            far_1 = (_e99 + (MS_FAR * pow((1.0 - clamp((ta_2 / MS_SNAP), 0.0, 1.0)), 5.0)));
        }
    }
    if (up_2) {
        float _e112 = f.y0_;
        float _e113 = far_1;
        f.y0_ = (_e112 + _e113);
    } else {
        float _e116 = far_1;
        f.shift = -(_e116);
    }
    MsFrame _e118 = f;
    return _e118;
}

bool ms_here(float t_3) {
    bool local_18 = false;
    if ((t_3 >= MS_ARRIVE)) {
        local_18 = (t_3 < 23.3);
    } else {
        local_18 = false;
    }
    bool _e8 = local_18;
    return _e8;
}

vec2 ms_local(MsFrame f_1, vec2 p_19) {
    vec2 r_10 = (p_19 - f_1.c);
    return vec2(((((dot(r_10, f_1.ax) - f_1.shift) - f_1.px) / f_1.sx) + f_1.px), (dot(r_10, f_1.sd) / f_1.sz));
}

vec2 ms_world(MsFrame f_2, vec2 q_2) {
    return ((f_2.c + (f_2.ax * ((f_2.shift + f_2.px) + ((q_2.x - f_2.px) * f_2.sx)))) + (f_2.sd * (q_2.y * f_2.sz)));
}

float ms_sponson(float x_6) {
    return (32.0 * (step(abs((x_6 + 150.0)), 70.0) + step(abs((x_6 - 130.0)), 70.0)));
}

float ms_half_w(float x_7) {
    float _e2 = ms_sponson(x_7);
    return min((MS_HW + _e2), (MS_HW - ((180.0 * (x_7 - 340.0)) / MS_TAPER)));
}

float ms_outline(vec2 q_3, float inset) {
    float d_3 = 0.0;
    vec2 a_21 = abs(q_3);
    float _e11 = ms_sponson(q_3.x);
    d_3 = max(((a_21.x - MS_HL) + inset), (((a_21.y - MS_HW) - _e11) + inset));
    float _e16 = d_3;
    d_3 = max(_e16, ((((a_21.x + a_21.y) - 760.0) + (inset * 1.4142)) * 0.7071));
    float _e29 = d_3;
    return max(_e29, ((((a_21.y + (0.8181818 * (q_3.x - 340.0))) - MS_HW) / sqrt((1.0 + (0.8181818 * 0.8181818)))) + inset));
}

float ms_hangar(vec2 q_4) {
    return max((abs((q_4.x - -290.0)) - 90.0), (abs((q_4.y - 0.0)) - 100.0));
}

float ms_tier(vec2 q_5, int k_3) {
    float d_4 = 0.0;
    if ((k_3 == 0)) {
        float _e9 = ms_outline(q_5, 30.0);
        float ridge = max((abs(q_5.y) - 70.0), _e9);
        float _e20 = ms_outline(q_5, 42.0);
        float engines = max(max((abs(q_5.y) - 170.0), (q_5.x + 430.0)), _e20);
        float _e23 = ms_hangar(q_5);
        return max(min(ridge, engines), -(_e23));
    }
    if ((k_3 == 1)) {
        float _e29 = ms_outline(q_5, 40.0);
        d_4 = _e29;
        float cell = floor((q_5.x / 140.0));
        float bay = max((abs((q_5.x - ((cell + 0.5) * 140.0))) - 36.0), (176.0 - abs(q_5.y)));
        float _e49 = d_4;
        float _e58 = fh21_(vec2(cell, ((sign(q_5.y) * 3.0) + 11.0)));
        d_4 = max(_e49, ((_e58 > 0.35) ? -(bay) : -1000000000.0));
        float trench = max((abs((abs(q_5.y) - 119.0)) - 7.0), (abs((q_5.x + 60.0)) - 360.0));
        float _e78 = d_4;
        float _e81 = ms_hangar(q_5);
        return max(max(_e78, -(trench)), -(_e81));
    }
    float _e93 = fh21_(vec2(floor((q_5.x / 100.0)), (sign(q_5.y) + 3.0)));
    float step_in = (step(0.5, _e93) * step(abs(q_5.x), 500.0));
    float _e102 = ms_outline(q_5, 0.0);
    return (_e102 + (8.0 * step_in));
}

float ms_eye(vec2 q_6) {
    return (length((q_6 - vec2(70.0, 0.0))) - MS_EYE_R);
}

float ms_tier_h(int k_4) {
    return ((k_4 < 2) ? ((k_4 == 0) ? 0.0 : MS_TIER_B) : ((k_4 == 2) ? MS_TIER_C : MS_TOP));
}

MsHit ms_recess(MsFrame f_3, vec3 cam_1, vec3 rd_3, float t_lo, float up, int which) {
    MsHit hit_1 = MsHit(0.0, vec2(0.0), 0.0, 0);
    float a_6 = 0.0;
    float b_4 = 0.0;
    int i_8 = 0;
    float t_c = (((f_3.y0_ + (up * f_3.sy)) - cam_1.y) / rd_3.y);
    vec2 _e19 = ms_local(f_3, (cam_1.xz + (rd_3.xz * t_c)));
    float _e20 = ms_hangar(_e19);
    float _e21 = ms_eye(_e19);
    if ((((which == 0) ? _e21 : _e20) < 0.0)) {
        hit_1.t = t_c;
        hit_1.q = _e19;
        hit_1.h = up;
        hit_1.kind = ((which == 0) ? 4 : 6);
        MsHit _e36 = hit_1;
        return _e36;
    }
    a_6 = t_lo;
    b_4 = t_c;
    bool loop_init_2 = true;
    while(true) {
        if (!loop_init_2) {
            int _e61 = i_8;
            i_8 = (_e61 + 1);
        }
        loop_init_2 = false;
        int _e41 = i_8;
        if ((_e41 < 5)) {
        } else {
            break;
        }
        {
            float _e44 = a_6;
            float _e45 = b_4;
            float m_4 = (0.5 * (_e44 + _e45));
            vec2 _e53 = ms_local(f_3, (cam_1.xz + (rd_3.xz * m_4)));
            float _e54 = ms_hangar(_e53);
            float _e55 = ms_eye(_e53);
            if ((((which == 0) ? _e55 : _e54) < 0.0)) {
                a_6 = m_4;
            } else {
                b_4 = m_4;
            }
        }
    }
    float _e65 = b_4;
    hit_1.t = _e65;
    float _e69 = b_4;
    vec2 _e72 = ms_local(f_3, (cam_1.xz + (rd_3.xz * _e69)));
    hit_1.q = _e72;
    float _e76 = b_4;
    hit_1.h = (((cam_1.y + (rd_3.y * _e76)) - f_3.y0_) / f_3.sy);
    hit_1.kind = ((which == 0) ? 5 : 7);
    MsHit _e89 = hit_1;
    return _e89;
}

MsHit ms_trace(MsFrame f_4, vec3 cam_2, vec3 rd_4) {
    MsHit hit_2 = MsHit(0.0, vec2(0.0), 0.0, 0);
    bool local_19 = false;
    int k_5 = 0;
    bool local_20 = false;
    bool local_21 = false;
    bool local_22 = false;
    float a_7 = 0.0;
    float b_5 = 0.0;
    int i_9 = 0;
    hit_2.t = 1000000000.0;
    hit_2.q = vec2(0.0);
    hit_2.h = 0.0;
    hit_2.kind = -1;
    if (!((rd_4.y < 0.001))) {
        local_19 = (cam_2.y > f_4.y0_);
    } else {
        local_19 = true;
    }
    bool _e23 = local_19;
    if (_e23) {
        MsHit _e24 = hit_2;
        return _e24;
    }
    vec2 pa = (cam_2.xz + (rd_4.xz * ((f_4.y0_ - cam_2.y) / rd_4.y)));
    vec2 pb = (cam_2.xz + (rd_4.xz * (((f_4.y0_ + (MS_TOP * f_4.sy)) - cam_2.y) / rd_4.y)));
    vec2 ab_3 = (pb - pa);
    vec2 _e50 = ms_world(f_4, vec2(0.0));
    float u_18 = clamp((dot((_e50 - pa), ab_3) / max(dot(ab_3, ab_3), 0.0001)), 0.0, 1.0);
    if ((length(((pa + (ab_3 * u_18)) - _e50)) > (640.0 * max(f_4.sx, f_4.sz)))) {
        MsHit _e68 = hit_2;
        return _e68;
    }
    bool loop_init_3 = true;
    while(true) {
        if (!loop_init_3) {
            int _e202 = k_5;
            k_5 = (_e202 + 1);
        }
        loop_init_3 = false;
        int _e71 = k_5;
        if ((_e71 < 3)) {
        } else {
            break;
        }
        {
            int _e75 = k_5;
            float _e76 = ms_tier_h(_e75);
            float t_lo_1 = (((f_4.y0_ + (_e76 * f_4.sy)) - cam_2.y) / rd_4.y);
            int _e85 = k_5;
            float _e88 = ms_tier_h((_e85 + 1));
            float t_hi = (((f_4.y0_ + (_e88 * f_4.sy)) - cam_2.y) / rd_4.y);
            vec2 _e100 = ms_local(f_4, (cam_2.xz + (rd_4.xz * t_lo_1)));
            int _e101 = k_5;
            if ((_e101 == 1)) {
                float _e106 = ms_hangar(_e100);
                local_20 = (_e106 < 0.0);
            } else {
                local_20 = false;
            }
            bool _e110 = local_20;
            if (_e110) {
                float _e114 = ms_outline(_e100, 40.0);
                local_21 = (_e114 < 0.0);
            } else {
                local_21 = false;
            }
            bool _e118 = local_21;
            if (_e118) {
                MsHit _e121 = ms_recess(f_4, cam_2, rd_4, t_lo_1, MS_HANGAR_UP, 1);
                return _e121;
            }
            int _e122 = k_5;
            float _e123 = ms_tier(_e100, _e122);
            if ((_e123 < 0.0)) {
                int _e126 = k_5;
                if ((_e126 == 0)) {
                    float _e131 = ms_eye(_e100);
                    local_22 = (_e131 < 0.0);
                } else {
                    local_22 = false;
                }
                bool _e135 = local_22;
                if (_e135) {
                    MsHit _e138 = ms_recess(f_4, cam_2, rd_4, t_lo_1, MS_EYE_UP, 0);
                    return _e138;
                }
                hit_2.t = t_lo_1;
                hit_2.q = _e100;
                int _e142 = k_5;
                float _e143 = ms_tier_h(_e142);
                hit_2.h = _e143;
                int _e145 = k_5;
                hit_2.kind = _e145;
                MsHit _e146 = hit_2;
                return _e146;
            }
            vec2 _e151 = ms_local(f_4, (cam_2.xz + (rd_4.xz * t_hi)));
            int _e152 = k_5;
            float _e153 = ms_tier(_e151, _e152);
            if ((_e153 < 0.0)) {
                a_7 = t_lo_1;
                b_5 = t_hi;
                i_9 = 0;
                bool loop_init_4 = true;
                while(true) {
                    if (!loop_init_4) {
                        int _e177 = i_9;
                        i_9 = (_e177 + 1);
                    }
                    loop_init_4 = false;
                    int _e160 = i_9;
                    if ((_e160 < 5)) {
                    } else {
                        break;
                    }
                    {
                        float _e163 = a_7;
                        float _e164 = b_5;
                        float m_5 = (0.5 * (_e163 + _e164));
                        vec2 _e172 = ms_local(f_4, (cam_2.xz + (rd_4.xz * m_5)));
                        int _e173 = k_5;
                        float _e174 = ms_tier(_e172, _e173);
                        if ((_e174 < 0.0)) {
                            b_5 = m_5;
                        } else {
                            a_7 = m_5;
                        }
                    }
                }
                float _e181 = b_5;
                hit_2.t = _e181;
                float _e185 = b_5;
                vec2 _e188 = ms_local(f_4, (cam_2.xz + (rd_4.xz * _e185)));
                hit_2.q = _e188;
                float _e192 = b_5;
                hit_2.h = (((cam_2.y + (rd_4.y * _e192)) - f_4.y0_) / f_4.sy);
                hit_2.kind = 3;
                MsHit _e201 = hit_2;
                return _e201;
            }
        }
    }
    MsHit _e205 = hit_2;
    return _e205;
}

vec4 ms_plates(vec2 q_7, float fp) {
    float _e10 = fh21_((floor((q_7 / vec2(48.0))) + vec2(17.0, 3.0)));
    vec2 size = vec2(((_e10 > 0.45) ? 24.0 : 48.0), ((_e10 > 0.75) ? 24.0 : 48.0));
    vec2 c_25 = floor((q_7 / size));
    vec2 fr = (q_7 - (c_25 * size));
    float e_6 = min(min(fr.x, (size.x - fr.x)), min(fr.y, (size.y - fr.y)));
    float seam = ((1.0 - smoothstep((0.45 * 0.5), (0.45 + fp), e_6)) * min(1.0, ((2.0 * 0.45) / max(fp, 0.001))));
    float _e59 = fh21_(((c_25 * vec2(1.0, 1.7)) + (size * 0.37)));
    return vec4(seam, _e59, size);
}

float ms_line(float d_5, float w_3, float fp_1) {
    float ww_1 = max(w_3, fp_1);
    return (exp(-(pow((d_5 / ww_1), 2.0))) * (w_3 / ww_1));
}

vec3 ms_env(vec3 r_4, vec3 haze, vec3 sun, float day) {
    float _e4 = luminance(haze);
    vec3 grey = mix(haze, vec3(_e4), 0.65);
    vec3 ground_1 = ((vec3(0.16, 0.17, 0.13) * (0.08 + (0.92 * day))) * mix(0.35, 1.0, smoothstep(-0.75, -0.3, r_4.y)));
    vec3 e_7 = mix(ground_1, (grey * 1.1), smoothstep(-0.28, 0.0, r_4.y));
    vec3 glare = (((vec3(1.0, 0.88, 0.7) * pow(max(dot(r_4, normalize(vec3(sun.x, -(abs(sun.y)), sun.z))), 0.0), 24.0)) * 1.1) * day);
    return (mix(e_7, (grey * 0.9), smoothstep(0.0, 0.5, r_4.y)) + glare);
}

vec3 ms_hull(MsHit h, MsFrame f_5, vec3 rd_5, float time_1, float lit, float chase_on, float core, float beam, vec3 focus, vec3 haze_1, float day_1, vec3 sun_1, float boost, float wake, float eng) {
    bool local_23 = false;
    bool local_24 = false;
    float tone = 1.0;
    float rough = 0.35;
    vec3 nl_1 = vec3(0.0, -1.0, 0.0);
    vec3 emit = vec3(0.0);
    bool local_25 = false;
    bool local_26 = false;
    bool local_27 = false;
    bool local_28 = false;
    bool local_29 = false;
    bool local_30 = false;
    bool local_31 = false;
    float s_2 = 0.0;
    bool local_32 = false;
    vec2 n2_ = vec2(0.0);
    bool local_33 = false;
    bool local_34 = false;
    bool local_35 = false;
    bool local_36 = false;
    vec3 c_11 = vec3(0.0);
    vec2 q_15 = h.q;
    float _e20 = _group_0_binding_4_fs.projection[1][1];
    float _e24 = _group_0_binding_4_fs.resolution.y;
    float pix = (2.0 / (_e20 * _e24));
    if (!((h.kind == 3))) {
        local_23 = (h.kind == 5);
    } else {
        local_23 = true;
    }
    bool _e38 = local_23;
    if (!(_e38)) {
        local_24 = (h.kind == 7);
    } else {
        local_24 = true;
    }
    bool wall = local_24;
    float fp_2 = ((h.t * pix) / (wall ? 0.6 : max(rd_5.y, 0.12)));
    vec3 X = (rd_5 * h.t);
    vec3 green = vec3(0.12, 1.5, 0.3);
    float _e78 = fh21_((floor((q_15 / vec2(23.0))) + vec2(77.0, 1.0)));
    float on_at = ((0.35 + ((0.25 * (q_15.x + MS_HL)) / 1120.0)) + (0.06 * _e78));
    float on_1 = smoothstep(on_at, (on_at + 0.05), wake);
    float chase = (pow((0.5 + (0.5 * sin(((q_15.x * 0.025) - (time_1 * 7.0))))), 6.0) * chase_on);
    float glow_1 = ((((0.25 + (0.9 * lit)) + (1.6 * chase)) * boost) * on_1);
    if ((h.kind <= 2)) {
        vec4 _e123 = ms_plates(q_15, fp_2);
        uvec3 _e131 = pcg3d(uvec3(ivec3(ivec2(floor((q_15 / _e123.zw))), 9)));
        vec3 hv_1 = (vec3(_e131) * 2.3283064e-10);
        nl_1 = normalize(vec3(((hv_1.x - 0.5) * 0.45), -1.0, ((hv_1.y - 0.5) * 0.45)));
        rough = (0.15 + (0.6 * hv_1.z));
        tone = (((0.55 + (0.7 * _e123.y)) * mix(1.0, 0.25, _e123.x)) * ((h.kind == 0) ? 0.85 : ((h.kind == 1) ? 1.0 : 1.1)));
        float _e175 = tone;
        float _e182 = gnoise2_(((q_15 * 0.006) + vec2(3.1, 7.7)));
        tone = (_e175 * (0.65 + (0.7 * _e182)));
        float _e198 = fh21_((floor((q_15 / vec2(6.0))) + vec2((_e123.y * 91.0), 5.0)));
        float _e199 = tone;
        tone = (_e199 * mix(1.0, (0.65 + ((0.7 * _e198) * _e198)), clamp((2.0 - (fp_2 / 3.0)), 0.0, 1.0)));
        float seam_d = (12.0 - (abs((fract((q_15.y / 24.0)) - 0.5)) * 24.0));
        float _e231 = gnoise2_(vec2((q_15.x * 0.015), (q_15.y * 0.45)));
        float streak = smoothstep(0.45, 0.75, _e231);
        float _e235 = tone;
        tone = (_e235 * (1.0 - (((0.45 * exp((-(seam_d) / 2.5))) * streak) * clamp((2.0 - (fp_2 / 2.0)), 0.0, 1.0))));
        if ((_e123.y > 0.82)) {
            vec2 rdl = vec2(dot(rd_5.xz, f_5.ax), dot(rd_5.xz, f_5.sd));
            vec2 qd = (q_15 + (rdl * (4.0 / max(rd_5.y, 0.2))));
            if (any(notEqual(floor((qd / _e123.zw)), floor((q_15 / _e123.zw))))) {
                float _e277 = tone;
                tone = (_e277 * 0.3);
            } else {
                vec2 gd = (abs((fract((qd / vec2(3.0))) - vec2(0.5))) * 3.0);
                float _e290 = tone;
                tone = (_e290 * mix(0.45, 0.7, clamp((min(gd.x, gd.y) / max(fp_2, 0.4)), 0.0, 1.0)));
                rough = 0.8;
            }
        } else {
            if ((_e123.y > 0.6)) {
                local_25 = (_e123.y < 0.7);
            } else {
                local_25 = false;
            }
            bool _e312 = local_25;
            if (_e312) {
                float _e313 = tone;
                tone = (_e313 * mix(1.0, (0.75 + (0.5 * smoothstep(0.15, 0.35, abs((fract((q_15.y / 2.5)) - 0.5))))), clamp((1.5 - fp_2), 0.0, 1.0)));
            } else {
                if ((_e123.y < 0.12)) {
                    float slot_1 = (step(abs((fract((q_15.x / 4.0)) - 0.5)), 0.3) * step(abs((fract((q_15.y / _e123.w)) - 0.5)), 0.3));
                    float _e356 = tone;
                    tone = (_e356 * mix(1.0, (1.0 - (0.85 * slot_1)), clamp((2.0 - (fp_2 / 1.5)), 0.0, 1.0)));
                }
            }
        }
        if ((h.kind == 1)) {
            local_26 = (abs(q_15.y) > 70.0);
        } else {
            local_26 = false;
        }
        bool _e379 = local_26;
        if (_e379) {
            float lz = ((abs(q_15.y) - 70.0) / 34.0);
            float fl = fract(lz);
            float _e387 = tone;
            float _e391 = fh21_(vec2(floor(lz), 61.0));
            tone = (_e387 * (0.85 + (0.3 * _e391)));
            float _e397 = tone;
            tone = ((_e397 * (1.0 - (0.5 * exp(((-(fl) * 34.0) / 2.5))))) + (0.9 * exp(((-((1.0 - fl)) * 34.0) / max(1.0, fp_2)))));
        }
        if ((h.kind == 2)) {
            vec2 fc = floor((q_15 / vec2(80.0, 60.0)));
            float _e433 = fh21_((fc + vec2(13.0, 29.0)));
            if ((_e433 > 0.62)) {
                local_27 = (abs(q_15.x) < 440.0);
            } else {
                local_27 = false;
            }
            bool _e443 = local_27;
            if (_e443) {
                float rdl_1 = dot(rd_5.xz, f_5.ax);
                float fin = smoothstep(0.3, 0.7, fract(((q_15.x / 3.0) + (0.2 * sign(rdl_1)))));
                float _e458 = tone;
                tone = (_e458 * mix(0.8, (0.45 + (0.7 * fin)), clamp((1.6 - (fp_2 / 1.5)), 0.0, 1.0)));
                rough = 0.5;
            }
        }
        if ((q_15.x > 310.0)) {
            local_28 = (h.kind > 0);
        } else {
            local_28 = false;
        }
        bool _e481 = local_28;
        if (_e481) {
            vec2 sc_1 = floor((q_15 / vec2(16.0)));
            float _e490 = fh21_((sc_1 + vec2(5.0, 83.0)));
            vec2 dv = (q_15 - ((sc_1 + vec2(0.5)) * 16.0));
            float dd = length(dv);
            if ((_e490 > 0.45)) {
                local_29 = (dd < 5.0);
            } else {
                local_29 = false;
            }
            bool _e505 = local_29;
            if (_e505) {
                nl_1 = normalize(vec3((dv.x / 5.0), -(sqrt(max((1.0 - ((dd * dd) / 25.0)), 0.05))), (dv.y / 5.0)));
                tone = 1.3;
                rough = 0.1;
                vec3 _e525 = emit;
                float _e531 = ms_line(dd, 0.6, fp_2);
                emit = (_e525 + (((vec3(0.4, 2.6, 0.5) * _e531) * step(0.75, _e490)) * step(0.6, fract(((time_1 * 0.7) + (_e490 * 9.0))))));
            } else {
                if ((_e490 > 0.3)) {
                    local_30 = (dd < 6.0);
                } else {
                    local_30 = false;
                }
                bool _e553 = local_30;
                if (_e553) {
                    float _e554 = tone;
                    tone = (_e554 * (0.4 + (0.6 * smoothstep(0.5, 1.0, (abs((fract((dd / 2.0)) - 0.5)) * 2.0)))));
                }
            }
        }
        if ((h.h >= MS_TOP)) {
            float _e576 = nl_1.y;
            nl_1.y = -(_e576);
        }
        float _e579 = ms_tier(q_15, h.kind);
        float edge_1 = -(_e579);
        if ((h.kind == 0)) {
            float _e592 = ms_eye(q_15);
            local_31 = (_e592 < 2.0);
        } else {
            local_31 = false;
        }
        bool _e596 = local_31;
        float bevel = ((1.0 - smoothstep(0.0, (2.5 + fp_2), edge_1)) * (_e596 ? 0.0 : 1.0));
        float _e601 = tone;
        tone = (_e601 + (1.2 * bevel));
        float _e605 = rough;
        rough = mix(_e605, 0.1, bevel);
        float _e620 = ms_line((abs((fract(((q_15.x / 120.0) + 0.5)) - 0.5)) * 120.0), 0.5, fp_2);
        float _e636 = fh21_(vec2(floor(((q_15.x / 120.0) + 0.5)), (floor((q_15.y / 70.0)) + 40.0)));
        s_2 = ((_e620 * 0.35) * step(0.4, _e636));
        if ((h.kind == 0)) {
            float _e644 = s_2;
            float _e651 = ms_line(abs((abs(q_15.y) - 20.0)), 0.5, fp_2);
            s_2 = (_e644 + (_e651 * 0.6));
        } else {
            float _e655 = s_2;
            float _e659 = ms_tier(q_15, (h.kind - 1));
            float _e663 = ms_line((_e659 - 1.4), 0.6, fp_2);
            s_2 = (_e655 + (_e663 * 1.3));
        }
        vec3 _e667 = emit;
        float _e668 = s_2;
        emit = (_e667 + ((green * _e668) * glow_1));
        if ((h.kind > 0)) {
            float row = floor((q_15.y / 6.0));
            float _e688 = fh21_((vec2(row, floor((q_15.x / 90.0))) + vec2(3.0, 17.0)));
            float wx = floor((q_15.x / 2.0));
            float _e698 = fh21_((vec2(wx, row) + vec2(41.0, 5.0)));
            if ((_e688 > 0.64)) {
                local_32 = (_e698 > 0.72);
            } else {
                local_32 = false;
            }
            bool _e706 = local_32;
            if (_e706) {
                float d_17 = length((q_15 - vec2(((wx * 2.0) + 1.0), ((row * 6.0) + 3.0))));
                float flick = (0.6 + (0.4 * step(0.2, fract(((_e698 * 13.0) + (floor((time_1 * 0.5)) * 0.37))))));
                vec3 _e733 = emit;
                float _e739 = ms_line(d_17, 0.45, fp_2);
                emit = (_e733 + (((((vec3(0.55, 1.5, 0.6) * _e739) * flick) * boost) * on_1) * 0.6));
            }
        }
        if ((h.kind == 2)) {
            float cx = floor((q_15.x / 40.0));
            float lx = ((cx * 40.0) + 20.0);
            float _e760 = ms_half_w(lx);
            float d_18 = length((q_15 - vec2(lx, (sign(q_15.y) * (_e760 - 14.0)))));
            float blink = step(0.82, fract(((time_1 * 0.9) - (cx * 0.11))));
            vec3 rc = ((q_15.y > 0.0) ? vec3(0.08, 1.1, 0.18) : vec3(0.4, 2.6, 0.5));
            vec3 _e787 = emit;
            float _e794 = ms_line(d_18, 1.3, fp_2);
            emit = (_e787 + (((mix(rc, vec3(3.5, 4.0, 3.5), blink) * _e794) * (0.6 + (1.4 * blink))) * boost));
        }
    } else {
        if ((h.kind == 4)) {
            vec2 e_8 = (q_15 - vec2(70.0, 0.0));
            float re = length(e_8);
            float ae = atan(e_8.y, e_8.x);
            float ke = floor(((ae / 1.0471976) + 0.5));
            float de = length((e_8 - (vec2(cos((ke * 1.0471976)), sin((ke * 1.0471976))) * 30.0)));
            float ribs = smoothstep(0.2, 0.6, (abs((fract(((ae / 1.0471976) * 4.0)) - 0.5)) * 2.0));
            tone = (0.45 + (0.4 * ribs));
            rough = 0.5;
            vec3 hot_2 = mix(vec3(0.15, 1.8, 0.35), vec3(3.5, 5.0, 3.6), core);
            vec3 _e854 = emit;
            emit = (_e854 + (hot_2 * (((1.0 - smoothstep(5.0, (5.0 + fp_2), de)) * (((0.3 * on_1) + (7.0 * core)) + (6.0 * beam))) + (exp((-(de) / 6.0)) * ((0.2 * on_1) + (2.5 * core))))));
            vec3 _e883 = emit;
            emit = (_e883 + ((vec3(4.5, 6.0, 4.5) * (1.0 - smoothstep(9.0, (9.0 + fp_2), re))) * (((0.2 * on_1) + (10.0 * core)) + (10.0 * beam))));
            vec3 _e905 = emit;
            float _e909 = ms_line((re - 18.0), 0.6, fp_2);
            float _e913 = ms_line((re - 42.0), 0.8, fp_2);
            emit = (_e905 + ((green * (_e909 + _e913)) * glow_1));
        } else {
            if ((h.kind == 6)) {
                vec2 hq = (q_15 - vec2(-290.0, 0.0));
                float _e937 = ms_line((abs((fract(((hq.y / 16.0) + 0.5)) - 0.5)) * 16.0), 1.2, fp_2);
                float docked = max(((abs((fract((hq.x / 30.0)) - 0.5)) * 30.0) - 9.0), ((abs((fract((hq.y / 16.0)) - 0.5)) * 16.0) - 4.0));
                float _e965 = fh21_(floor((hq / vec2(30.0))));
                tone = (0.35 * (0.8 + (0.4 * _e965)));
                rough = 0.7;
                vec3 inner_2 = ((vec3(0.8, 1.6, 0.9) * (0.25 + (1.2 * _e937))) * on_1);
                vec3 _e983 = emit;
                emit = (_e983 + (inner_2 * ((docked < 0.0) ? 0.1 : 1.0)));
            } else {
                if ((h.kind == 3)) {
                    int k_12 = ((h.h > MS_TIER_B) ? ((h.h > MS_TIER_C) ? 2 : 1) : 0);
                    float _e1012 = ms_tier((q_15 + vec2(1.0, 0.0)), k_12);
                    float _e1017 = ms_tier((q_15 - vec2(1.0, 0.0)), k_12);
                    float _e1023 = ms_tier((q_15 + vec2(0.0, 1.0)), k_12);
                    float _e1028 = ms_tier((q_15 - vec2(0.0, 1.0)), k_12);
                    n2_ = vec2((_e1012 - _e1017), (_e1023 - _e1028));
                } else {
                    if ((h.kind == 5)) {
                        n2_ = (vec2(70.0, 0.0) - q_15);
                    } else {
                        vec2 hq_1 = (q_15 - vec2(-290.0, 0.0));
                        n2_ = (((abs(hq_1.x) - 90.0) > (abs(hq_1.y) - 100.0)) ? vec2(-(sign(hq_1.x)), 0.0) : vec2(0.0, -(sign(hq_1.y))));
                    }
                }
                vec2 _e1062 = n2_;
                vec2 _e1063 = n2_;
                n2_ = (_e1062 / vec2(max(length(_e1063), 0.0001)));
                float _e1070 = n2_.x;
                float _e1072 = n2_.y;
                nl_1 = vec3(_e1070, 0.0, _e1072);
                float _e1076 = n2_.y;
                float _e1079 = n2_.x;
                float u_19 = ((h.kind == 5) ? (atan(q_15.y, (q_15.x - MS_EM_X)) * MS_EYE_R) : dot(q_15, vec2(-(_e1076), _e1079)));
                float deck = (abs((fract((h.h / 5.0)) - 0.5)) * 5.0);
                float deck_l = mix(mix(0.45, 1.0, clamp(((deck - 0.3) / max((fp_2 * 0.5), 0.2)), 0.0, 1.0)), 0.93, smoothstep(0.7, 2.2, fp_2));
                float _e1125 = fh21_(vec2(floor((u_19 / 30.0)), 9.0));
                tone = ((0.8 * deck_l) * (0.75 + (0.4 * _e1125)));
                float _e1136 = fh21_(vec2(floor((u_19 / 30.0)), 19.0));
                rough = (0.3 + (0.4 * _e1136));
                vec2 wc = vec2(floor((u_19 / 3.5)), floor((h.h / 5.0)));
                float _e1153 = fh21_((wc + vec2(3.0, 51.0)));
                float win = ((step(((h.kind == 7) ? 0.55 : 0.88), _e1153) * step(1.2, deck)) * step(abs((fract((u_19 / 3.5)) - 0.5)), 0.3));
                vec3 _e1173 = emit;
                emit = (_e1173 + (((((vec3(0.45, 1.5, 0.5) * win) * clamp((1.6 - (fp_2 / 2.5)), 0.0, 1.0)) * boost) * on_1) * ((h.kind == 7) ? 2.0 : 1.0)));
                vec3 _e1195 = emit;
                float _e1200 = ms_line((MS_TOP - h.h), 0.8, fp_2);
                emit = (_e1195 + (((green * _e1200) * glow_1) * ((h.kind == 3) ? 1.0 : 0.0)));
                if ((h.kind == 3)) {
                    float _e1217 = n2_.x;
                    local_33 = (_e1217 > 0.8);
                } else {
                    local_33 = false;
                }
                bool _e1221 = local_33;
                if (_e1221) {
                    local_34 = (q_15.x > 556.0);
                } else {
                    local_34 = false;
                }
                bool _e1228 = local_34;
                if (_e1228) {
                    float rib = (abs((fract((q_15.y / 14.0)) - 0.5)) * 14.0);
                    float _e1238 = tone;
                    tone = (_e1238 * mix(1.0, (0.5 + (0.6 * smoothstep(1.0, 3.0, rib))), clamp((2.0 - (fp_2 / 2.0)), 0.0, 1.0)));
                    vec3 _e1254 = emit;
                    float _e1260 = ms_line(abs((h.h - 75.0)), 1.2, fp_2);
                    emit = (_e1254 + (((green * _e1260) * (0.4 + glow_1)) * 1.5));
                }
                if ((h.kind == 3)) {
                    float _e1274 = n2_.x;
                    local_35 = (_e1274 < -0.8);
                } else {
                    local_35 = false;
                }
                bool _e1278 = local_35;
                if (_e1278) {
                    bool big_1 = (h.h > MS_TIER_C);
                    float pitch = (big_1 ? 90.0 : 50.0);
                    float r_11 = (big_1 ? 34.0 : 14.0);
                    float zc = ((floor((q_15.y / pitch)) + 0.5) * pitch);
                    float vc = (big_1 ? 103.0 : 14.0);
                    float d_19 = length(vec2((q_15.y - zc), (h.h - vc)));
                    if ((abs(zc) < (big_1 ? 200.0 : 160.0))) {
                        local_36 = (d_19 < (r_11 * 1.3));
                    } else {
                        local_36 = false;
                    }
                    bool _e1314 = local_36;
                    if (_e1314) {
                        float _e1315 = tone;
                        tone = (_e1315 * mix(1.0, 0.25, step(d_19, r_11)));
                        float _e1323 = ms_line((d_19 - r_11), 1.5, fp_2);
                        float bell = ((_e1323 * 1.5) + ((1.0 - smoothstep((r_11 * 0.2), r_11, d_19)) * 1.2));
                        vec3 _e1334 = emit;
                        emit = (_e1334 + ((mix(vec3(0.2, 1.8, 0.4), vec3(3.0, 5.0, 3.2), clamp((eng - 1.0), 0.0, 1.0)) * bell) * eng));
                    }
                }
            }
        }
    }
    float _e1357 = nl_1.x;
    float _e1360 = nl_1.y;
    float _e1372 = nl_1.z;
    vec3 n_4 = normalize((((vec3(f_5.ax.x, 0.0, f_5.ax.y) * _e1357) + vec3(0.0, _e1360, 0.0)) + (vec3(f_5.sd.x, 0.0, f_5.sd.y) * _e1372)));
    vec3 r_12 = reflect(rd_5, n_4);
    float cosv = max(dot(-(rd_5), n_4), 0.0);
    float fres = (0.45 + (0.55 * pow((1.0 - cosv), 5.0)));
    vec3 _e1389 = ms_env(r_12, haze_1, sun_1, day_1);
    float _e1390 = luminance(haze_1);
    float _e1404 = rough;
    vec3 env = mix(_e1389, (((mix(haze_1, vec3(_e1390), 0.65) * 0.6) + (vec3(0.08, 0.085, 0.07) * day_1)) * 0.6), (_e1404 * 0.8));
    vec3 sun_c = ((vec3(2.5, 2.3, 2.0) * day_1) * step(0.0, sun_1.y));
    float _e1420 = rough;
    float _e1426 = rough;
    vec3 glint = ((((sun_c * pow(max(dot(r_12, sun_1), 0.0), mix(300.0, 20.0, _e1420))) * (1.0 - _e1426)) * max(dot(n_4, sun_1), 0.0)) * 4.0);
    float _e1440 = tone;
    vec3 metal = (vec3(0.42, 0.43, 0.44) * _e1440);
    c_11 = ((metal * ((env * fres) + glint)) + (((metal * 0.04) * (haze_1 + (vec3(0.1) * day_1))) * max(dot(n_4, sun_1), 0.0)));
    vec3 lf = (X - focus);
    vec3 _e1459 = c_11;
    vec3 _e1464 = ship_tint(vec3(0.4, 2.0, 0.6));
    c_11 = (_e1459 + (((((metal * _e1464) * ((core * 0.8) + (beam * 1.6))) * 4000.0) / vec3((dot(lf, lf) + 2500.0))) * 0.3));
    float hz = (1.0 - exp((-(h.t) / 3000.0)));
    vec3 _e1489 = c_11;
    vec3 _e1495 = emit;
    vec3 _e1496 = ship_tint(_e1495);
    return (mix(_e1489, (haze_1 * 0.6), (hz * 0.35)) + (_e1496 * exp((-(h.t) / 3000.0))));
}

vec2 ms_air(vec2 uv_3, vec3 cam_3, vec3 p0_, bool sky0_, float stir, float tr, float wake_1, MsFrame base_1, MsFrame f_6, float time_2, float seed_16, float k_6) {
    vec2 off = vec2(0.0);
    bool local_37 = false;
    bool local_38 = false;
    bool local_39 = false;
    bool local_40 = false;
    bool local_41 = false;
    bool local_42 = false;
    bool local_43 = false;
    bool local_44 = false;
    bool local_45 = false;
    if ((stir > 0.001)) {
        local_37 = !(sky0_);
    } else {
        local_37 = false;
    }
    bool _e21 = local_37;
    if (_e21) {
        local_38 = (abs(((p0_.y - CLOUD_Y) - 2.0)) < 6.0);
    } else {
        local_38 = false;
    }
    bool _e33 = local_38;
    if (_e33) {
        float _e41 = gnoise2_(((p0_.xz * 0.012) + vec2((time_2 * 0.35), seed_16)));
        float _e50 = gnoise2_(((p0_.xz * 0.012) + vec2(7.0, (time_2 * 0.3))));
        vec2 sw = (vec2(_e41, _e50) - vec2(0.5));
        vec2 _e55 = off;
        off = (_e55 + ((((sw * 0.014) * stir) * stir) * k_6));
    }
    vec3 _e63 = world_offset(uv_3, RAY_DEPTH);
    vec3 rd0_ = normalize(_e63);
    if ((tr > 0.0)) {
        local_39 = (tr < 6.0);
    } else {
        local_39 = false;
    }
    bool _e72 = local_39;
    if (_e72) {
        local_40 = (abs(rd0_.y) > 0.001);
    } else {
        local_40 = false;
    }
    bool _e80 = local_40;
    if (_e80) {
        float t_cl = ((CLOUD_Y - cam_3.y) / rd0_.y);
        if ((t_cl > 0.0)) {
            if (!(sky0_)) {
                local_42 = (t_cl < (length((p0_ - cam_3)) + 40.0));
            } else {
                local_42 = true;
            }
            bool _e99 = local_42;
            local_41 = _e99;
        } else {
            local_41 = false;
        }
        bool _e101 = local_41;
        if (_e101) {
            float rr_1 = length(((cam_3.xz + (rd0_.xz * t_cl)) - base_1.c));
            float ripple = (exp(-(pow(((rr_1 - (tr * 650.0)) / (40.0 + (tr * 15.0))), 2.0))) * exp((-(tr) * 0.8)));
            vec3 _e133 = project_rel((vec3(base_1.c.x, CLOUD_Y, base_1.c.y) - cam_3));
            vec2 rdir = (uv_3 - _e133.xy);
            vec2 _e136 = off;
            off = (_e136 + (((((rdir / vec2(max(length(rdir), 0.0001))) * ripple) * 0.012) * _e133.z) * k_6));
        }
    }
    if ((wake_1 > 0.0)) {
        local_43 = (wake_1 < 1.2);
    } else {
        local_43 = false;
    }
    bool _e156 = local_43;
    if (_e156) {
        local_44 = (rd0_.y > 0.001);
    } else {
        local_44 = false;
    }
    bool _e163 = local_44;
    if (_e163) {
        local_45 = (cam_3.y < base_1.y0_);
    } else {
        local_45 = false;
    }
    bool _e170 = local_45;
    if (_e170) {
        vec2 _e182 = ms_local(f_6, (cam_3.xz + (rd0_.xz * (((base_1.y0_ + 20.0) - cam_3.y) / rd0_.y))));
        float _e184 = ms_tier(_e182, 2);
        float m_6 = (exp(-(pow((_e184 / 18.0), 2.0))) * (1.0 - (wake_1 / 1.2)));
        if ((m_6 > 0.01)) {
            float _e207 = gnoise2_(((uv_3 * vec2(120.0, 60.0)) + vec2(0.0, (time_2 * 6.0))));
            float _e217 = gnoise2_(((uv_3 * vec2(120.0, 60.0)) + vec2(17.0, (time_2 * 5.0))));
            vec2 hw = (vec2(_e207, _e217) - vec2(0.5));
            vec2 _e222 = off;
            off = (_e222 + (((hw * 0.006) * m_6) * k_6));
        }
    }
    vec2 _e228 = off;
    return _e228;
}

vec3 ms_arrival_fx(MsFrame f_7, MsFrame base_2, vec3 cam_4, vec3 rd_6, bool sky_1, float scene_len_1, float ta, int mode_1, int style_2, bool blurring, bool present, float k_7) {
    vec3 add = vec3(0.0);
    bool local_46 = false;
    bool local_47 = false;
    bool local_48 = false;
    bool local_49 = false;
    bool local_50 = false;
    bool local_51 = false;
    bool local_52 = false;
    bool local_53 = false;
    int j = 0;
    bool local_54 = false;
    if ((style_2 == 1)) {
        local_46 = (ta >= 0.0);
    } else {
        local_46 = false;
    }
    bool _e22 = local_46;
    if (_e22) {
        local_47 = (ta < MS_IN);
    } else {
        local_47 = false;
    }
    bool _e28 = local_47;
    if (_e28) {
        vec2 _e31 = ms_world(f_7, vec2(0.0));
        vec2 _e40 = ms_world(f_7, vec2(0.0));
        vec3 pc_1 = (vec3(_e31.x, (f_7.y0_ + (40.0 * f_7.sy)), _e40.y) - cam_4);
        float tp = dot(pc_1, rd_6);
        if ((tp > 0.0)) {
            if (!(sky_1)) {
                local_49 = (tp < scene_len_1);
            } else {
                local_49 = true;
            }
            bool _e54 = local_49;
            local_48 = _e54;
        } else {
            local_48 = false;
        }
        bool _e56 = local_48;
        if (_e56) {
            float ang_4 = (length((pc_1 - (rd_6 * tp))) / tp);
            float born = pow((1.0 - f_7.sx), 1.5);
            vec3 _e66 = add;
            add = (_e66 + ((((vec3(4.0, 6.0, 4.0) * exp(-(pow((ang_4 / 0.0025), 2.0)))) + ((vec3(0.4, 1.6, 0.5) * exp((-(ang_4) / 0.012))) * 0.5)) * born) * k_7));
        }
    }
    if ((style_2 == 2)) {
        local_50 = (ta > -0.3);
    } else {
        local_50 = false;
    }
    bool _e100 = local_50;
    if (_e100) {
        local_51 = (ta < 0.06);
    } else {
        local_51 = false;
    }
    bool _e106 = local_51;
    if (_e106) {
        bool up_3 = (mode_1 == 4);
        float head = (MS_HL - (30000.0 * pow(clamp((-(ta) / 0.3), 0.0, 1.0), 2.0)));
        vec2 _e123 = ms_world(base_2, vec2((up_3 ? 0.0 : head), 0.0));
        vec2 _e130 = ms_world(base_2, vec2((up_3 ? 0.0 : (head - 30000.0)), 0.0));
        float ya = (base_2.y0_ + (up_3 ? ((MS_TOP - head) + MS_HL) : 30.0));
        vec3 _e151 = ray_seg(rd_6, (vec3(_e123.x, ya, _e123.y) - cam_4), (vec3(_e130.x, (ya + (up_3 ? 30000.0 : 0.0)), _e130.y) - cam_4));
        float w_9 = max(3.0, (_e151.y * 0.0015));
        if (!(sky_1)) {
            local_52 = (_e151.y > scene_len_1);
        } else {
            local_52 = false;
        }
        bool _e163 = local_52;
        float vis = (_e163 ? 0.0 : 1.0);
        vec3 _e167 = add;
        add = (_e167 + (((((((vec3(1.2, 2.6, 1.5) * exp(-(pow((_e151.x / w_9), 2.0)))) * (3.0 / w_9)) * 2.0) * smoothstep(-0.3, -0.1, ta)) * (1.0 - smoothstep(0.0, 0.06, ta))) * vis) * k_7));
    }
    if (blurring) {
        local_53 = present;
    } else {
        local_53 = false;
    }
    bool _e200 = local_53;
    if (_e200) {
        bool loop_init_5 = true;
        while(true) {
            if (!loop_init_5) {
                int _e280 = j;
                j = (_e280 + 1);
            }
            loop_init_5 = false;
            int _e203 = j;
            if ((_e203 < 5)) {
            } else {
                break;
            }
            {
                int _e206 = j;
                float zc_1 = ((float(_e206) - 2.0) * 90.0);
                vec2 _e214 = ms_world(f_7, vec2(-560.0, zc_1));
                vec2 _e217 = ms_world(f_7, vec2(-820.0, zc_1));
                vec3 _e236 = ray_seg(rd_6, (vec3(_e214.x, (f_7.y0_ + (103.0 * f_7.sy)), _e214.y) - cam_4), (vec3(_e217.x, (f_7.y0_ + (103.0 * f_7.sy)), _e217.y) - cam_4));
                float w_10 = max((16.0 + (30.0 * _e236.z)), (_e236.y * 0.0015));
                if (!(sky_1)) {
                    local_54 = (_e236.y > scene_len_1);
                } else {
                    local_54 = false;
                }
                bool _e252 = local_54;
                float vis_1 = (_e252 ? 0.0 : 1.0);
                vec3 _e256 = add;
                add = (_e256 + ((((((vec3(0.4, 2.2, 0.6) * exp(-(pow((_e236.x / w_10), 2.0)))) * (16.0 / w_10)) * (1.0 - _e236.z)) * 0.8) * vis_1) * k_7));
            }
        }
    }
    vec3 _e283 = add;
    vec3 _e284 = ship_tint(_e283);
    return _e284;
}

vec3 ms_charge_fx(MsFrame f_8, vec3 cam_5, vec3 rdb, vec3 focus_1, bool sky_2, float scene_len_2, float ship_t, float conv_env, float core_env, bool present_1, float time_3, float k_8) {
    vec3 add_1 = vec3(0.0);
    bool local_55 = false;
    int i_10 = 0;
    bool local_56 = false;
    bool local_57 = false;
    bool local_58 = false;
    bool local_59 = false;
    if ((conv_env > 0.001)) {
        local_55 = present_1;
    } else {
        local_55 = false;
    }
    bool _e20 = local_55;
    if (_e20) {
        bool loop_init_6 = true;
        while(true) {
            if (!loop_init_6) {
                int _e124 = i_10;
                i_10 = (_e124 + 1);
            }
            loop_init_6 = false;
            int _e24 = i_10;
            if ((_e24 < 6)) {
            } else {
                break;
            }
            {
                int _e27 = i_10;
                float a_22 = ((float(_e27) * TAU) / 6.0);
                vec2 _e40 = ms_world(f_8, vec2((MS_EM_X + (cos(a_22) * 30.0)), (sin(a_22) * 30.0)));
                vec3 e3_ = (vec3(_e40.x, (f_8.y0_ + MS_EYE_UP), _e40.y) - cam_5);
                vec3 _e48 = ray_seg(rdb, e3_, focus_1);
                float w_11 = max((1.2 + (0.8 * core_env)), (_e48.y * 0.0012));
                if (!(sky_2)) {
                    local_56 = (_e48.y > scene_len_2);
                } else {
                    local_56 = false;
                }
                bool _e63 = local_56;
                if (!(_e63)) {
                    local_57 = (_e48.y > (ship_t + 1.0));
                } else {
                    local_57 = true;
                }
                bool _e72 = local_57;
                float vis_2 = (_e72 ? 0.0 : 1.0);
                int _e78 = i_10;
                float flick_1 = (0.8 + (0.2 * sin(((time_3 * 40.0) + (float(_e78) * 2.1)))));
                vec3 _e88 = add_1;
                add_1 = (_e88 + (((((((vec3(2.6, 4.8, 2.6) * exp(-(pow((_e48.x / (w_11 * 0.5)), 2.0)))) + (vec3(0.15, 1.4, 0.3) * exp(-(pow((_e48.x / (w_11 * 2.5)), 2.0))))) * (1.2 / w_11)) * conv_env) * flick_1) * vis_2) * k_8));
            }
        }
    }
    if ((core_env > 0.001)) {
        float tc_1 = dot(focus_1, rdb);
        if ((tc_1 > 0.0)) {
            float dc_1 = length((focus_1 - (rdb * tc_1)));
            float R_1 = ((1.0 + (3.5 * core_env)) * (1.0 + (0.08 * sin((time_3 * 33.0)))));
            if (!(sky_2)) {
                local_58 = (tc_1 > scene_len_2);
            } else {
                local_58 = false;
            }
            bool _e152 = local_58;
            if (!(_e152)) {
                local_59 = (tc_1 > (ship_t + 2.0));
            } else {
                local_59 = true;
            }
            bool _e160 = local_59;
            float vis_3 = (_e160 ? 0.2 : 1.0);
            vec3 _e164 = add_1;
            add_1 = (_e164 + ((((((vec3(5.0, 6.0, 5.0) * exp(-(pow((dc_1 / R_1), 2.0)))) + ((vec3(0.6, 2.6, 0.8) * exp((-(dc_1) / R_1))) * 0.9)) + ((vec3(0.12, 0.7, 0.2) * exp((-(dc_1) / (R_1 * 5.0)))) * 0.4)) * core_env) * vis_3) * k_8));
        }
    }
    vec3 _e203 = add_1;
    vec3 _e204 = ship_tint(_e203);
    return _e204;
}

float cp_w(uint i_11) {
    uint _e1 = md_len();
    if ((i_11 >= _e1)) {
        return 0.0;
    }
    uint _e4 = md_at(i_11);
    return uintBitsToFloat(_e4);
}

int cp_n() {
    float _e1 = cp_w(0u);
    return min(int((_e1 + 0.5)), CP_NMAX);
}

vec2 cp_dir() {
    float _e1 = cp_w(1u);
    float _e3 = cp_w(2u);
    return vec2(_e1, _e3);
}

vec3 cp_wind() {
    float _e1 = cp_w(3u);
    float _e3 = cp_w(4u);
    return vec3(_e1, 0.0, _e3);
}

vec4 cp_bomb(int b_6) {
    uint o_4 = (CP_B + (CP_BW * uint(b_6)));
    float _e8 = cp_w((o_4 + 1u));
    float _e11 = cp_w((o_4 + 3u));
    float _e14 = cp_w((o_4 + 2u));
    float _e15 = cp_w(o_4);
    return vec4(_e8, _e11, _e14, _e15);
}

float cp_size(int b_7) {
    float _e8 = cp_w(((CP_B + (CP_BW * uint(b_7))) + 4u));
    return max(_e8, 0.5);
}

float cp_plane_along(float t_4) {
    float _e2 = cp_w(13u);
    float _e4 = cp_w(10u);
    float _e6 = cp_w(11u);
    return (_e2 + (_e4 * (t_4 - _e6)));
}

float cp_release(int b_8) {
    float _e2 = cp_w(11u);
    float _e4 = cp_w(12u);
    int _e6 = cp_n();
    return (_e2 + (_e4 * ((float(b_8) / max(float((_e6 - 1)), 1.0)) - 0.5)));
}

vec3 cp_fall(int b_9, float t_5) {
    vec4 _e2 = cp_bomb(b_9);
    float _e3 = cp_release(b_9);
    vec2 _e4 = cp_dir();
    float _e6 = cp_w(8u);
    float _e9 = cp_w(9u);
    float _e15 = cp_plane_along(_e3);
    vec3 rel = (vec3(_e6, 629.0, _e9) + (vec3(_e4.x, 0.0, _e4.y) * _e15));
    float u_20 = clamp(((t_5 - _e3) / max((_e2.w - _e3), 0.1)), 0.0, 1.0);
    float fwd = (1.0 - ((1.0 - u_20) * (1.0 - u_20)));
    return vec3(mix(rel.x, _e2.x, fwd), mix(rel.y, _e2.y, (u_20 * u_20)), mix(rel.z, _e2.z, fwd));
}

float cp_ellipsoid(vec3 e, vec3 r_5) {
    float k0_ = length((e / r_5));
    float k1_ = length((e / (r_5 * r_5)));
    return ((k0_ * (k0_ - 1.0)) / max(k1_, 0.0001));
}

float cp_smin(float a_8, float b_10, float k_9) {
    float h_7 = clamp((0.5 + ((0.5 * (b_10 - a_8)) / k_9)), 0.0, 1.0);
    return (mix(b_10, a_8, h_7) - ((k_9 * h_7) * (1.0 - h_7)));
}

float cp_dome(vec3 p_20) {
    float hmax = 0.0;
    uint c_12 = 0u;
    vec3 b_23 = floor((p_20 - vec3(0.5)));
    bool loop_init_7 = true;
    while(true) {
        if (!loop_init_7) {
            uint _e83 = c_12;
            c_12 = (_e83 + 1u);
        }
        loop_init_7 = false;
        uint _e9 = c_12;
        if ((_e9 < 8u)) {
        } else {
            break;
        }
        {
            uint _e12 = c_12;
            uint _e16 = c_12;
            uint _e22 = c_12;
            vec3 o_5 = vec3(float((_e12 & 1u)), float(((_e16 >> 1u) & 1u)), float((_e22 >> 2u)));
            vec3 cell_1 = (b_23 + o_5);
            uvec3 q_16 = uvec3(ivec3(cell_1));
            uint _e35 = pcg((q_16.z + 81u));
            uint _e37 = pcg((q_16.y ^ _e35));
            uint _e39 = pcg((q_16.x ^ _e37));
            vec3 jit = ((vec3(float((_e39 & 1023u)), float(((_e39 >> 10u) & 1023u)), float(((_e39 >> 20u) & 1023u))) * 0.00068426196) + vec3(0.15));
            uint _e59 = pcg(_e39);
            float sz = (0.7 + ((0.55 * float((_e59 & 1023u))) / 1023.0));
            vec3 e_9 = ((cell_1 + jit) - p_20);
            float _e71 = hmax;
            hmax = max(_e71, (sz * sqrt(clamp((1.0 - ((dot(e_9, e_9) * 1.7) / (sz * sz))), 0.0, 1.0))));
        }
    }
    float _e86 = hmax;
    return _e86;
}

vec3 cp_rot(int k_10, vec3 p_21) {
    if ((k_10 == 0)) {
        return (mat3x3(vec3(-0.0014, 0.9977, -0.0674), vec3(-0.2224, -0.066, -0.9727), vec3(-0.975, 0.0136, 0.222)) * p_21);
    }
    if ((k_10 == 1)) {
        return (mat3x3(vec3(-0.6616, 0.1124, 0.7414), vec3(-0.4826, -0.8205, -0.3063), vec3(0.5739, -0.5605, 0.5971)) * p_21);
    }
    return (mat3x3(vec3(-0.9891, -0.1223, 0.0816), vec3(0.0968, -0.9594, -0.2651), vec3(0.1107, -0.2543, 0.9608)) * p_21);
}

float cp_land(vec2 q_8) {
    float _e2 = cp_w(CP_HF);
    if ((_e2 < 2.0)) {
        return 0.0;
    }
    uint n_5 = uint((_e2 + 0.5));
    uint _e9 = md_len();
    if ((_e9 < (1032u + (n_5 * n_5)))) {
        return 0.0;
    }
    float _e16 = cp_w(1025u);
    float step_ = ((2.0 * _e16) / (_e2 - 1.0));
    vec2 fc_1 = clamp(((q_8 + vec2(_e16)) / vec2(step_)), vec2(0.0), vec2((_e2 - 1.001)));
    uvec2 i0_ = uvec2(floor(fc_1));
    vec2 t_8 = (fc_1 - floor(fc_1));
    uint b_24 = ((1032u + (i0_.y * n_5)) + i0_.x);
    uint _e42 = md_at(b_24);
    uint _e45 = md_at((b_24 + 1u));
    uint _e47 = md_at((b_24 + n_5));
    uint _e51 = md_at(((b_24 + n_5) + 1u));
    uvec4 c_26 = uvec4(_e42, _e45, _e47, _e51);
    vec4 hv_2 = ((vec4((c_26 & uvec4(65535u))) / vec4(8.0)) - vec4(512.0));
    return mix(mix(hv_2.x, hv_2.y, t_8.x), mix(hv_2.z, hv_2.w, t_8.x), t_8.y);
}

vec3 cp_body_dim(float a_9, float s_3) {
    if ((s_3 > 1.4)) {
        float _e9 = cp_cap;
        return vec3(min(((CP_FR * s_3) * 1.5), _e9), (((CP_FH * s_3) * (1.0 + (0.008 * min(a_9, 25.0)))) + ((CP_FR * s_3) * 0.7)), (s_3 * (3.0 + (2.6 * min(a_9, 24.0)))));
    }
    float R_2 = (((26.0 * s_3) * (0.25 + (0.75 * (1.0 - exp((-(a_9) / 0.3)))))) * (1.0 + (0.02 * a_9)));
    float H_3 = (s_3 * ((11.0 + (16.0 * (1.0 - exp((-(a_9) / 0.7))))) + (0.35 * min(a_9, 25.0))));
    return vec3(R_2, H_3, (s_3 * ((3.0 * min(a_9, 2.0)) + (0.15 * a_9))));
}

void cp_final_prep(float a_10, float s_4, uint hsh) {
    vec3 wd = vec3(0.0);
    int i_12 = 0;
    float t0_ = 0.0;
    float hf = 0.0;
    float rad = 0.0;
    float off_1 = 0.0;
    float tau_1 = 0.0;
    vec3 c_13 = vec3(0.0);
    bool local_60 = false;
    vec3 _e3 = cp_wind();
    wd = _e3;
    vec3 _e9 = wd;
    vec3 _e10 = wd;
    vec3 _e16 = wd;
    wd = ((length(_e16) > 0.05) ? (_e9 / vec3(max(length(_e10), 0.0001))) : vec3(1.0, 0.0, 0.0));
    float H_4 = ((CP_FH * s_4) * (1.0 + (0.008 * min(a_10, 25.0))));
    float lean = (s_4 * (3.0 + (2.6 * min(a_10, 24.0))));
    float grow = (1.0 + (0.012 * max((a_10 - 6.0), 0.0)));
    float _e46 = cp_cap;
    float fit = min(1.0, (_e46 / ((CP_FR * s_4) * 1.5)));
    cp_ft1_ = vec4(0.0, 0.0, 0.0, 0.0);
    bool loop_init_8 = true;
    while(true) {
        if (!loop_init_8) {
            int _e307 = i_12;
            i_12 = (_e307 + 1);
        }
        loop_init_8 = false;
        int _e62 = i_12;
        if ((_e62 < CP_NF)) {
        } else {
            break;
        }
        {
            int _e65 = i_12;
            uint iu = uint(_e65);
            float _e68 = mh(iu, hsh, 1520u);
            float _e70 = mh(iu, hsh, 1521u);
            float _e72 = mh(iu, hsh, 1522u);
            t0_ = 0.0;
            hf = 0.0;
            rad = 0.0;
            off_1 = 0.0;
            tau_1 = 0.0;
            int _e83 = i_12;
            if ((_e83 < 5)) {
                t0_ = (0.25 * _e68);
                int _e88 = i_12;
                hf = ((0.75 + (0.3 * (float(_e88) / 5.0))) + (0.05 * _e70));
                rad = ((CP_FR * s_4) * (0.55 + (0.2 * _e72)));
                off_1 = ((CP_FR * s_4) * (0.35 + (0.65 * _e70)));
                tau_1 = (0.55 + (0.35 * _e72));
            } else {
                int _e117 = i_12;
                if ((_e117 < 11)) {
                    t0_ = (0.2 + (1.3 * _e68));
                    int _e124 = i_12;
                    hf = ((0.38 + (0.3 * (float((_e124 - 5)) / 6.0))) + (0.06 * _e70));
                    rad = ((CP_FR * s_4) * (0.45 + (0.15 * _e72)));
                    off_1 = ((CP_FR * s_4) * (0.3 + (0.6 * _e70)));
                    tau_1 = (0.8 + (0.5 * _e72));
                } else {
                    int _e155 = i_12;
                    t0_ = (0.5 + ((4.6 * (float((_e155 - 11)) + _e68)) / 7.0));
                    hf = (0.08 + (0.42 * _e70));
                    rad = ((CP_FR * s_4) * (0.3 + (0.14 * _e72)));
                    off_1 = ((CP_FR * s_4) * (0.1 + (0.35 * _e72)));
                    tau_1 = (1.0 + (0.9 * _e68));
                }
            }
            float _e188 = t0_;
            float sg = (a_10 - _e188);
            if ((sg <= 0.0)) {
                int _e193 = i_12;
                cp_fq[_e193] = vec4(0.0, -10000.0, 0.0, 0.0);
                continue;
            }
            float _e201 = tau_1;
            float rise = (1.0 - exp((-(sg) / _e201)));
            float _e206 = rad;
            float _e208 = tau_1;
            float r_13 = (((_e206 * (0.22 + (0.78 * (1.0 - exp((-(sg) / (0.45 * _e208))))))) * grow) * fit);
            float _e222 = hf;
            float hh_1 = (5.0 + ((_e222 * H_4) * rise));
            float foot = clamp(((hh_1 - 5.0) / (0.45 * H_4)), 0.0, 1.0);
            float spread_1 = (((0.35 + (0.65 * rise)) * (0.15 + ((0.85 * foot) * foot))) * fit);
            float _e246 = mh(iu, hsh, 1523u);
            float ang_5 = (TAU * _e246);
            float _e249 = off_1;
            float _e253 = off_1;
            vec3 _e257 = wd;
            c_13 = (vec3(((cos(ang_5) * _e249) * spread_1), hh_1, ((sin(ang_5) * _e253) * spread_1)) + (_e257 * (lean * pow(clamp((hh_1 / H_4), 0.0, 1.0), 1.6))));
            float _e268 = c_13.y;
            float _e270 = c_13.y;
            c_13.y = (_e268 - (12.0 * (1.0 - smoothstep(10.0, 70.0, _e270))));
            int _e279 = i_12;
            float rr_2 = (r_13 * ((_e279 >= 11) ? 0.8 : 1.0));
            int _e287 = i_12;
            vec3 _e289 = c_13;
            cp_fq[_e287] = vec4(_e289, rr_2);
            int _e291 = i_12;
            if ((_e291 >= 11)) {
                float _e297 = c_13.y;
                float _e300 = cp_ft1_.y;
                local_60 = (_e297 >= _e300);
            } else {
                local_60 = false;
            }
            bool _e303 = local_60;
            if (_e303) {
                vec3 _e305 = c_13;
                cp_ft1_ = vec4(_e305, rr_2);
            }
        }
    }
    float _e313 = cp_ft1_.w;
    cp_ft0_ = vec4(0.0, -12.0, 0.0, min((max(_e313, 1.0) * 1.3), ((((8.0 + (34.0 * clamp((a_10 / 1.2), 0.0, 1.0))) * s_4) * 0.8) * fit)));
    float _e338 = cp_ft1_.w;
    cp_ft1_.w = (_e338 * 0.8);
    float _e359 = cp_cap;
    float skr = min((((12.0 + (52.0 * clamp((a_10 / 1.8), 0.0, 1.0))) * s_4) * (1.0 + (0.01 * max((a_10 - 2.0), 0.0)))), (_e359 * 1.25));
    cp_fsk = vec4(0.0, (9.0 * s_4), 0.0, skr);
    return;
}

float cp_final_d(vec3 p_22, vec4 B, vec2 S) {
    float d_6 = 1000000.0;
    int i_13 = 0;
    vec3 q_17 = (p_22 - B.xyz);
    bool loop_init_9 = true;
    while(true) {
        if (!loop_init_9) {
            int _e52 = i_13;
            i_13 = (_e52 + 1);
        }
        loop_init_9 = false;
        int _e9 = i_13;
        if ((_e9 < CP_NF)) {
        } else {
            break;
        }
        {
            int _e13 = i_13;
            vec4 fq = cp_fq[_e13];
            if ((fq.w <= 0.0)) {
                continue;
            }
            float low = (1.0 - smoothstep(0.0, 60.0, fq.y));
            vec3 e_10 = ((q_17 - fq.xyz) * vec3((1.0 - (0.25 * low)), (1.0 + (0.6 * low)), (1.0 - (0.25 * low))));
            float _e41 = d_6;
            float _e51 = cp_smin(_e41, ((length(e_10) - fq.w) / (1.0 + (0.6 * low))), 18.0);
            d_6 = _e51;
        }
    }
    float _e57 = cp_fsk.w;
    if ((_e57 > 0.0)) {
        float _e60 = d_6;
        float _e68 = cp_fsk.w;
        float _e71 = cp_fsk.y;
        float _e76 = cp_fsk.w;
        float _e78 = cp_ellipsoid((q_17 - vec3(0.0, -4.0, 0.0)), vec3(_e68, (_e71 + 4.0), _e76));
        float _e80 = cp_smin(_e60, _e78, 16.0);
        d_6 = _e80;
    }
    float _e83 = cp_ft1_.w;
    if ((_e83 > 0.0)) {
        vec4 _e87 = cp_ft1_;
        vec4 _e90 = cp_ft0_;
        vec3 ab_4 = (_e87.xyz - _e90.xyz);
        vec4 _e94 = cp_ft0_;
        float u_21 = clamp((dot((q_17 - _e94.xyz), ab_4) / max(dot(ab_4, ab_4), 1.0)), 0.0, 1.0);
        float _e103 = d_6;
        vec4 _e105 = cp_ft0_;
        float _e113 = cp_ft0_.w;
        float _e116 = cp_ft1_.w;
        float _e120 = cp_smin(_e103, (length(((q_17 - _e105.xyz) - (ab_4 * u_21))) - mix(_e113, _e116, u_21)), 14.0);
        d_6 = _e120;
    }
    float _e121 = d_6;
    return (_e121 + ((1.0 - S.y) * 30.0));
}

float cp_body_d(vec3 p_23, vec4 B_1, vec2 S_1, uint hsh_1) {
    float d_7 = 0.0;
    uint k_11 = 0u;
    if ((S_1.y <= 0.0)) {
        return 1000000.0;
    }
    if ((S_1.x > 1.4)) {
        float _e11 = cp_final_d(p_23, B_1, S_1);
        return _e11;
    }
    vec3 _e14 = cp_body_dim(B_1.w, S_1.x);
    vec3 _e17 = cp_wind();
    vec3 q_18 = ((p_23 - B_1.xyz) - (_e17 * (0.4 * B_1.w)));
    float _e38 = cp_ellipsoid((q_18 - vec3(0.0, (0.3 * _e14.y), 0.0)), vec3((_e14.x * 0.8), _e14.y, (_e14.x * 0.8)));
    d_7 = _e38;
    float sk_1 = (_e14.x * ((S_1.x > 1.4) ? 1.05 : 1.25));
    float _e48 = d_7;
    float _e55 = cp_ellipsoid(q_18, vec3(sk_1, ((0.35 * _e14.y) + 2.0), sk_1));
    float _e59 = cp_smin(_e48, _e55, (6.0 * S_1.x));
    d_7 = _e59;
    bool loop_init_10 = true;
    while(true) {
        if (!loop_init_10) {
            uint _e120 = k_11;
            k_11 = (_e120 + 1u);
        }
        loop_init_10 = false;
        uint _e62 = k_11;
        if ((_e62 < 4u)) {
        } else {
            break;
        }
        {
            uint _e66 = k_11;
            float _e68 = mh(_e66, hsh_1, 97u);
            float ang_6 = (TAU * _e68);
            uint _e71 = k_11;
            float _e73 = mh(_e71, hsh_1, 98u);
            float rr_3 = (_e14.x * (0.25 + (0.4 * _e73)));
            uint _e80 = k_11;
            float _e82 = mh(_e80, hsh_1, 99u);
            uint _e89 = k_11;
            float _e91 = mh(_e89, hsh_1, 100u);
            float hy = ((_e14.y * (0.45 + (0.4 * _e82))) + (_e14.z * (0.5 + (0.5 * _e91))));
            uint _e99 = k_11;
            float _e101 = mh(_e99, hsh_1, 101u);
            float rad_1 = (_e14.x * (0.32 + (0.12 * _e101)));
            vec3 c_27 = vec3((cos(ang_6) * rr_3), hy, (sin(ang_6) * rr_3));
            float _e112 = d_7;
            float _e119 = cp_smin(_e112, (length((q_18 - c_27)) - rad_1), (8.0 * S_1.x));
            d_7 = _e119;
        }
    }
    float _e123 = d_7;
    return (_e123 + (((1.0 - S_1.y) * 0.6) * _e14.x));
}

vec2 cp_bodies(vec3 p_24, vec4 B0_, vec2 S0_, uint h0_, vec4 B1_, vec2 S1_, uint h1_, vec4 B2_, vec2 S2_, uint h2_) {
    float w_4 = 0.0;
    float m_1 = 0.0;
    float _e10 = cp_body_d(p_24, B0_, S0_, h0_);
    float _e11 = cp_body_d(p_24, B1_, S1_, h1_);
    float _e12 = cp_body_d(p_24, B2_, S2_, h2_);
    m_1 = _e10;
    float _e16 = m_1;
    if ((_e11 < _e16)) {
        m_1 = _e11;
        w_4 = 1.0;
    }
    float _e19 = m_1;
    if ((_e12 < _e19)) {
        m_1 = _e12;
        w_4 = 2.0;
    }
    float _e23 = cp_smin(_e10, _e11, 10.0);
    float _e25 = cp_smin(_e23, _e12, 10.0);
    float _e26 = w_4;
    return vec2(_e25, _e26);
}

vec3 cp_lumps(vec3 p_25, float d0_, float a_11, bool fine, float sc) {
    float d_8 = 0.0;
    float fray = 0.5;
    bool local_61 = false;
    float up_4 = ((sc > 1.5) ? ((2.2 * a_11) + (10.0 * min(a_11, 1.5))) : ((1.6 * min(a_11, 6.0)) + (0.3 * a_11)));
    vec4 _e24 = _group_0_binding_4_fs.camera_position;
    vec3 _e31 = cp_wind();
    vec3 q_19 = ((((p_25 + _e24.xyz) - vec3(0.0, up_4, 0.0)) - (_e31 * (0.5 * a_11))) / vec3(sc));
    vec3 _e41 = cp_rot(1, (q_19 * 0.03846154));
    float _e42 = gnoise3_(_e41);
    vec3 _e52 = cp_rot(2, ((q_19 * 0.09090909) + vec3(9.2, (-0.1 * a_11), 4.4)));
    float _e53 = gnoise3_(_e52);
    vec3 _e63 = cp_rot(0, ((q_19 * 0.06666667) + (0.3 * vec3((_e53 - 0.5)))));
    float _e64 = cp_dome(_e63);
    vec3 _e74 = cp_rot(1, ((q_19 * 0.15384616) + vec3(0.0, (-0.3 * a_11), 1.3)));
    float _e75 = cp_dome(_e74);
    float crisp = (1.0 - ((0.7 * smoothstep(14.0, 26.0, a_11)) * step(1.5, sc)));
    d_8 = (d0_ - ((((((10.0 * (_e64 - 0.45)) * crisp) + ((4.0 * (_e75 - 0.45)) * crisp)) + (8.0 * (_e42 - 0.5))) + (4.0 * (_e53 - 0.5))) * sc));
    if (fine) {
        float _e114 = d_8;
        local_61 = (_e114 < 6.0);
    } else {
        local_61 = false;
    }
    bool _e118 = local_61;
    if (_e118) {
        vec3 _e128 = cp_rot(2, ((q_19 * 0.3846154) + vec3(1.7, (-0.5 * a_11), -2.1)));
        float _e129 = cp_dome(_e128);
        float _e130 = d_8;
        d_8 = (_e130 - ((1.4 * (_e129 - 0.45)) * sc));
        vec3 _e140 = cp_rot(0, (q_19 * 0.8333333));
        float _e147 = gnoise3_((_e140 + vec3(5.0, 1.0, (-0.8 * a_11))));
        fray = _e147;
        float _e148 = d_8;
        float _e149 = fray;
        d_8 = (_e148 - ((1.2 * (_e149 - 0.5)) * sc));
    }
    float _e156 = d_8;
    float _e162 = fray;
    return vec3(_e156, (_e64 * (0.45 + (0.55 * _e75))), _e162);
}

vec2 cp_dust(vec3 q_9, float h_1, float time_4, int n_2) {
    float dsum = 0.0;
    float hmax_1 = 0.0;
    int b_11 = 0;
    bool loop_init_11 = true;
    while(true) {
        if (!loop_init_11) {
            int _e119 = b_11;
            b_11 = (_e119 + 1);
        }
        loop_init_11 = false;
        int _e10 = b_11;
        if ((_e10 < n_2)) {
        } else {
            break;
        }
        {
            int _e12 = b_11;
            vec4 _e13 = cp_bomb(_e12);
            float a_23 = (time_4 - _e13.w);
            if ((a_23 <= 0.0)) {
                continue;
            }
            int _e18 = b_11;
            float _e19 = cp_size(_e18);
            float _e35 = cp_cap;
            int _e38 = b_11;
            float Rd = min((_e19 * ((52.0 * (1.0 - exp((-(a_23) / 1.0)))) + (1.0 * min(a_23, 15.0)))), ((_e38 == (n_2 - 1)) ? (_e35 * 1.35) : 1000000000.0));
            float r_14 = length((q_9.xz - _e13.xz));
            if ((r_14 > (Rd + 22.0))) {
                continue;
            }
            float ww_2 = (6.0 + (0.12 * Rd));
            float rim = (exp(-(pow(((r_14 - Rd) / ww_2), 2.0))) * (0.25 + (0.75 * exp((-(a_23) / 4.0)))));
            float inside = (smoothstep((Rd + 3.0), (Rd - 14.0), r_14) * (0.3 + (0.7 * exp((-(a_23) / 7.0)))));
            float db = ((0.9 * rim) + (0.4 * inside));
            float _e90 = dsum;
            dsum = (_e90 + db);
            float _e92 = hmax_1;
            hmax_1 = max(_e92, (((_e19 * ((9.0 + (20.0 * (1.0 - exp((-(a_23) / 1.4))))) + (0.6 * min(a_23, 22.0)))) * (0.8 + (0.4 * rim))) * clamp((db * 2.5), 0.0, 1.0)));
        }
    }
    float _e122 = dsum;
    if ((_e122 <= 0.003)) {
        return vec2(0.0, 0.0);
    }
    float _e128 = dsum;
    float _e129 = hmax_1;
    return vec2(_e128, _e129);
}

vec2 cp_front(vec3 p_26, vec3 C, vec3 Cf, float a_12, float amp, float hs_1, float quick, float inner) {
    bool local_62 = false;
    vec3 q_20 = (p_26 - Cf);
    float r_15 = length(q_20.xz);
    vec4 _e13 = _group_0_binding_4_fs.camera_position;
    vec3 w_12 = (p_26 + _e13.xyz);
    vec3 qg = (p_26 - C);
    float _e19 = cp_land(qg.xz);
    float h_8 = (qg.y - _e19);
    if (!((h_8 > (70.0 * hs_1)))) {
        local_62 = (h_8 < -4.0);
    } else {
        local_62 = true;
    }
    bool _e30 = local_62;
    if (_e30) {
        return vec2(0.0, h_8);
    }
    float rf = (CP_V * a_12);
    float _e46 = gnoise3_(((w_12 * vec3(0.11111111, 0.16666667, 0.11111111)) + vec3(0.0, (-1.2 * a_12), 0.0)));
    float _e55 = gnoise3_(((w_12 * 0.2857143) + vec3(5.0, (-2.0 * a_12), 1.0)));
    float sf = ((((rf - r_15) + ((_e46 - 0.5) * 14.0)) + ((_e55 - 0.5) * 5.0)) - (0.25 * max(h_8, 0.0)));
    if ((sf < -3.0)) {
        return vec2(0.0, h_8);
    }
    float since = (max(sf, 0.0) / CP_V);
    float _e88 = gnoise3_(((w_12 * 0.02631579) + vec3(0.0, (-0.3 * a_12), 9.0)));
    float rise_1 = ((1.0 + (0.8 * smoothstep(0.0, 25.0, sf))) - (0.7 * smoothstep(30.0, 140.0, sf)));
    float hw_1 = ((((((4.5 + (0.006 * r_15)) * rise_1) * (0.35 + (1.2 * _e46))) * (0.6 + (0.8 * _e88))) + (1.5 * min(since, 6.0))) * hs_1);
    float up_5 = (smoothstep(hw_1, (hw_1 * 0.35), h_8) * smoothstep(-4.0, 0.0, h_8));
    float lead_1 = smoothstep(-3.0, 1.5, sf);
    float wall_1 = (1.6 * exp((-(sf) / (9.0 + (0.015 * r_15)))));
    float haze_3 = (((0.009 * exp(((-(since) * quick) / 2.5))) + (0.0025 * exp(((-(since) * quick) / 6.0)))) * (0.5 + _e55));
    float mid = smoothstep(inner, (inner * 3.0), r_15);
    float low_1 = ((((0.22 * exp(((-(since) * quick) / 3.0))) * smoothstep(0.0, 30.0, sf)) * exp((-(max(h_8, 0.0)) / (2.5 + (2.0 * _e46))))) * smoothstep(0.35, 0.7, _e88));
    return vec2(((((((((wall_1 * clamp(((1.5 * _e46) + (0.25 * _e55)), 0.0, 1.0)) * (0.35 + (1.3 * _e88))) + haze_3) * up_5) + low_1) * lead_1) * mid) * amp), h_8);
}

vec4 cp_front_march(vec3 rd_7, vec3 C_1, vec3 Cf_1, float a_13, float amp_1, float hs_2, float quick_1, float inner_1, float t0_1, float t1_, float j_1, vec3 dcol, vec3 amb) {
    float tr_1 = 1.0;
    vec3 acc_1 = vec3(0.0);
    bool local_63 = false;
    vec2 seg[3] = vec2[3](vec2(0.0), vec2(0.0), vec2(0.0));
    int ns[3] = int[3](14, 0, 0);
    bool local_64 = false;
    int order[3] = int[3](0, 2, 1);
    int si = 0;
    bool local_65 = false;
    bool local_66 = false;
    int i_14 = 0;
    float rf_1 = (CP_V * a_13);
    float a2_ = max(dot(rd_7.xz, rd_7.xz), 1e-8);
    float bb = -(dot(rd_7.xz, Cf_1.xz));
    float cc_1 = dot(Cf_1.xz, Cf_1.xz);
    float Ro = (rf_1 + 12.0);
    float Ri = max((rf_1 - 60.0), 0.0);
    float dout = ((bb * bb) - (a2_ * (cc_1 - (Ro * Ro))));
    float din = ((bb * bb) - (a2_ * (cc_1 - (Ri * Ri))));
    if (!((t1_ <= t0_1))) {
        local_63 = (dout <= 0.0);
    } else {
        local_63 = true;
    }
    bool _e55 = local_63;
    if (_e55) {
        vec3 _e56 = acc_1;
        float _e57 = tr_1;
        return vec4(_e56, _e57);
    }
    float oa_1 = ((-(bb) - sqrt(dout)) / a2_);
    float ob = ((-(bb) + sqrt(dout)) / a2_);
    seg = vec2[3](vec2(oa_1, ob), vec2(0.0, -1.0), vec2(0.0, -1.0));
    if ((din > 0.0)) {
        local_64 = (Ri > 0.0);
    } else {
        local_64 = false;
    }
    bool _e88 = local_64;
    if (_e88) {
        float ia = ((-(bb) - sqrt(din)) / a2_);
        float ib = ((-(bb) + sqrt(din)) / a2_);
        seg[0] = vec2(oa_1, ia);
        seg[1] = vec2(ib, ob);
        seg[2] = vec2(ia, ib);
        ns = int[3](10, 8, 5);
    }
    bool loop_init_12 = true;
    while(true) {
        if (!loop_init_12) {
            int _e243 = si;
            si = (_e243 + 1);
        }
        loop_init_12 = false;
        int _e114 = si;
        if ((_e114 < 3)) {
        } else {
            break;
        }
        {
            int _e117 = si;
            int k2_ = order[_e117];
            float _e122 = seg[k2_].x;
            float sa = max(_e122, t0_1);
            float _e126 = seg[k2_].y;
            float sb = min(_e126, t1_);
            int n_6 = ns[k2_];
            if (!((n_6 == 0))) {
                local_65 = (sb <= sa);
            } else {
                local_65 = true;
            }
            bool _e137 = local_65;
            if (!(_e137)) {
                float _e141 = tr_1;
                local_66 = (_e141 < 0.02);
            } else {
                local_66 = true;
            }
            bool _e145 = local_66;
            if (_e145) {
                continue;
            }
            i_14 = 0;
            bool loop_init_13 = true;
            while(true) {
                if (!loop_init_13) {
                    int _e240 = i_14;
                    i_14 = (_e240 + 1);
                }
                loop_init_13 = false;
                int _e148 = i_14;
                if ((_e148 < n_6)) {
                } else {
                    break;
                }
                {
                    int _e150 = i_14;
                    float u0_ = ((float(_e150) + j_1) / float(n_6));
                    int _e155 = i_14;
                    float u1_ = (((float(_e155) + j_1) + 1.0) / float(n_6));
                    float t_9 = (sa + (((sb - sa) * u0_) * u0_));
                    float dt_2 = ((sb - sa) * ((u1_ * u1_) - (u0_ * u0_)));
                    vec3 p_29 = (rd_7 * t_9);
                    vec2 _e172 = cp_front(p_29, C_1, Cf_1, a_13, amp_1, hs_2, quick_1, inner_1);
                    float den_3 = (_e172.x * smoothstep(2.0, 30.0, t_9));
                    if ((den_3 <= 0.001)) {
                        continue;
                    }
                    float al_1 = (1.0 - exp(((-(den_3) * dt_2) * 0.3)));
                    vec4 _e189 = _group_0_binding_4_fs.camera_position;
                    vec3 wq = (p_29 + _e189.xyz);
                    float _e205 = gnoise3_(((wq * vec3(0.11111111, 0.16666667, 0.11111111)) + vec3(0.0, ((-1.2 * a_13) + 0.5), 0.0)));
                    float lo_3 = ((0.45 + (0.55 * clamp((_e172.y / 8.0), 0.0, 1.0))) * (0.55 + (0.7 * _e205)));
                    vec3 _e219 = acc_1;
                    float _e220 = tr_1;
                    acc_1 = (_e219 + ((_e220 * al_1) * ((dcol * lo_3) + ((amb * 0.6) * vec3(0.62, 0.55, 0.34)))));
                    float _e233 = tr_1;
                    tr_1 = (_e233 * (1.0 - al_1));
                    float _e237 = tr_1;
                    if ((_e237 < 0.02)) {
                        break;
                    }
                }
            }
        }
    }
    vec3 _e246 = acc_1;
    float _e247 = tr_1;
    return vec4(_e246, _e247);
}

CpChunk cp_chunk(int i_15, float a_14, vec3 C_2) {
    CpChunk o_1 = CpChunk(vec3(0.0), vec3(0.0), 0.0, 0.0);
    uint b_25 = (CP_DB + (CP_DW * uint(i_15)));
    float _e11 = cp_w((b_25 + 5u));
    float tau_2 = (a_14 - _e11);
    float _e16 = cp_w((b_25 + 6u));
    o_1.s = _e16;
    o_1.live = 0.0;
    if ((tau_2 <= 0.0)) {
        CpChunk _e21 = o_1;
        return _e21;
    }
    float _e22 = cp_w(b_25);
    float _e25 = cp_w((b_25 + 1u));
    vec3 dir_2 = vec3(_e22, 0.0, _e25);
    float _e30 = cp_w((b_25 + 3u));
    float _e33 = cp_w((b_25 + 4u));
    float _e40 = cp_w((b_25 + 7u));
    float ek = (exp((-(0.06) * a_14)) * _e40);
    float e_11 = ((1.0 - ek) / 0.06);
    float _e49 = cp_w((b_25 + 2u));
    o_1.p = ((C_2 + (dir_2 * (_e49 + (_e30 * e_11)))) + vec3(0.0, ((1.5 + (_e33 * e_11)) - ((9.8 * (tau_2 - e_11)) / 0.06)), 0.0));
    o_1.v = ((dir_2 * (_e30 * ek)) + vec3(0.0, (((_e33 + (9.8 / 0.06)) * ek) - (9.8 / 0.06)), 0.0));
    o_1.live = 1.0;
    CpChunk _e79 = o_1;
    return _e79;
}

float cp_burn(float a_15, bool big) {
    float life = (big ? 22.0 : 13.0);
    return (smoothstep(0.15, 0.8, a_15) * (1.0 - smoothstep((life * 0.4), life, a_15)));
}

CpLit cp_lights(vec3 C_3, float time_5, int latest, int lastb) {
    CpLit o_2 = CpLit(vec4(0.0), vec4(0.0), vec2(0.0));
    int j_2 = 0;
    o_2.l0_ = vec4(0.0);
    o_2.l1_ = vec4(0.0);
    o_2.r = vec2(1.0);
    if ((latest < 0)) {
        CpLit _e16 = o_2;
        return _e16;
    }
    bool loop_init_14 = true;
    while(true) {
        if (!loop_init_14) {
            int _e80 = j_2;
            j_2 = (_e80 + 1);
        }
        loop_init_14 = false;
        int _e19 = j_2;
        if ((_e19 < 2)) {
        } else {
            break;
        }
        {
            int _e22 = j_2;
            int b_26 = (latest - _e22);
            if ((b_26 < 0)) {
                continue;
            }
            vec4 _e26 = cp_bomb(b_26);
            float a_24 = (time_5 - _e26.w);
            float _e29 = cp_size(b_26);
            bool big_2 = (b_26 == lastb);
            vec3 _e33 = cp_body_dim(max(a_24, 0.05), _e29);
            float g_2 = (((((2.0 * exp((-(a_24) / 0.15))) + (0.8 * exp((-(a_24) / 0.45)))) * _e29) * (big_2 ? 1.4 : 1.0)) * step(0.0, a_24));
            vec4 l_1 = vec4(((C_3 + _e26.xyz) + vec3(0.0, (0.35 * _e33.y), 0.0)), g_2);
            int _e65 = j_2;
            if ((_e65 == 0)) {
                o_2.l0_ = l_1;
                o_2.r.x = (_e33.x * 0.6);
            } else {
                o_2.l1_ = l_1;
                o_2.r.y = (_e33.x * 0.6);
            }
        }
    }
    CpLit _e83 = o_2;
    return _e83;
}

vec3 cp_lit_at(CpLit lt, vec3 p_27) {
    vec3 d0_1 = (p_27 - lt.l0_.xyz);
    vec3 d1_ = (p_27 - lt.l1_.xyz);
    float g_3 = ((lt.l0_.w / (1.0 + (dot(d0_1, d0_1) / (lt.r.x * lt.r.x)))) + (lt.l1_.w / (1.0 + (dot(d1_, d1_) / (lt.r.y * lt.r.y)))));
    return (vec3(2.6, 1.1, 0.3) * g_3);
}

vec3 cp_flames(vec3 rd_8, vec3 c_14, float rr, float hh, float sink, float lim, float j_3, float time_6, float key, float I) {
    bool local_67 = false;
    float t0_2 = 0.0;
    float t1_1 = 0.0;
    vec3 acc_2 = vec3(0.0);
    int i_16 = 0;
    bool local_68 = false;
    float a2_1 = dot(rd_8.xz, rd_8.xz);
    if (!((a2_1 < 1e-8))) {
        local_67 = (I <= 0.0);
    } else {
        local_67 = true;
    }
    bool _e21 = local_67;
    if (_e21) {
        return vec3(0.0);
    }
    float bb_1 = -(dot(rd_8.xz, c_14.xz));
    float disc = ((bb_1 * bb_1) - (a2_1 * (dot(c_14.xz, c_14.xz) - (rr * rr))));
    if ((disc <= 0.0)) {
        return vec3(0.0);
    }
    float sq = sqrt(disc);
    t0_2 = max(((-(bb_1) - sq) / a2_1), 0.0);
    t1_1 = min(((-(bb_1) + sq) / a2_1), lim);
    if ((abs(rd_8.y) > 1e-5)) {
        float ya_1 = (((c_14.y - sink) - 1.0) / rd_8.y);
        float yb = ((c_14.y + hh) / rd_8.y);
        float _e66 = t0_2;
        t0_2 = max(_e66, min(ya_1, yb));
        float _e69 = t1_1;
        t1_1 = min(_e69, max(ya_1, yb));
    }
    float _e72 = t1_1;
    float _e73 = t0_2;
    if ((_e72 <= _e73)) {
        return vec3(0.0);
    }
    float _e77 = t1_1;
    float _e78 = t0_2;
    float dt_3 = ((_e77 - _e78) / 6.0);
    bool loop_init_15 = true;
    while(true) {
        if (!loop_init_15) {
            int _e229 = i_16;
            i_16 = (_e229 + 1);
        }
        loop_init_15 = false;
        int _e87 = i_16;
        if ((_e87 < 6)) {
        } else {
            break;
        }
        {
            float _e90 = t0_2;
            int _e91 = i_16;
            vec3 p_30 = (rd_8 * (_e90 + ((float(_e91) + j_3) * dt_3)));
            vec3 q_21 = (p_30 - c_14);
            float r_16 = (length(q_21.xz) / rr);
            float h_9 = (q_21.y + (sink * clamp((1.0 - (r_16 * r_16)), 0.0, 1.0)));
            if (!((h_9 < -0.5))) {
                local_68 = (r_16 > 1.0);
            } else {
                local_68 = true;
            }
            bool _e116 = local_68;
            if (_e116) {
                continue;
            }
            vec4 _e119 = _group_0_binding_4_fs.camera_position;
            vec3 w_13 = (p_30 + _e119.xyz);
            float _e127 = gnoise3_(vec3((w_13.xz / vec2(5.0)), key));
            float pch = smoothstep(0.38, 0.68, _e127);
            if ((pch <= 0.0)) {
                continue;
            }
            float _e148 = gnoise3_((vec3((w_13.x / 1.6), ((w_13.y / 2.6) - (time_6 * 3.2)), (w_13.z / 1.6)) + vec3(key)));
            float top_1 = ((hh * (0.35 + (0.65 * pch))) * (0.4 + (0.6 * I)));
            float u_22 = (max(h_9, 0.0) / max(top_1, 0.3));
            if ((((((_e148 * 1.21) + 0.99) - 0.5) - (u_22 * 1.15)) <= 0.0)) {
                continue;
            }
            float _e190 = gnoise3_((vec3((w_13.x / 0.7), ((w_13.y / 1.1) - (time_6 * 5.5)), (w_13.z / 0.7)) - vec3(key)));
            float den_4 = ((clamp((((((0.55 * _e148) + (0.45 * _e190)) * 2.2) - 0.5) - (u_22 * 1.15)), 0.0, 1.0) * pch) * smoothstep(1.0, 0.8, r_16));
            if ((den_4 > 0.0)) {
                vec3 hot_3 = mix(vec3(2.4, 1.15, 0.3), vec3(1.3, 0.24, 0.04), clamp((u_22 * 1.2), 0.0, 1.0));
                vec3 _e223 = acc_2;
                acc_2 = (_e223 + ((hot_3 * den_4) * min(dt_3, 3.0)));
            }
        }
    }
    vec3 _e232 = acc_2;
    return ((_e232 * I) * 0.35);
}

void cp_over(inout vec4 h_2, vec3 c_15, float x_8) {
    vec4 _e3 = h_2;
    float _e11 = h_2.w;
    h_2 = vec4(((_e3.xyz * (1.0 - x_8)) + (c_15 * x_8)), (_e11 * (1.0 - x_8)));
    return;
}

vec2 cp_sphere(vec3 rd_9, vec3 c_16, float r_6) {
    float b_27 = dot(rd_9, c_16);
    float h_10 = (((b_27 * b_27) - dot(c_16, c_16)) + (r_6 * r_6));
    if ((h_10 < 0.0)) {
        return vec2(1.0, -1.0);
    }
    float s_14 = sqrt(h_10);
    return vec2(max((b_27 - s_14), 0.0), (b_27 + s_14));
}

CpOut carpetbomb(StageIn in_1, uint stage, vec4 up_1, float up_t) {
    vec2 uv_4 = vec2(0.0);
    float d_9 = 0.0;
    vec3 col = vec3(0.0);
    vec4 hc = vec4(0.0, 0.0, 0.0, 1.0);
    int latest_1 = -1;
    int b_12 = 0;
    bool local_69 = false;
    bool local_70 = false;
    bool local_71 = false;
    bool local_72 = false;
    float gust = 0.0;
    int b_13 = 0;
    bool local_73 = false;
    bool local_74 = false;
    vec3 skyl = vec3(0.0);
    float nsk = 1.0;
    int s_5 = 0;
    bool local_75 = false;
    bool local_76 = false;
    int b_14 = 0;
    bool local_77 = false;
    bool local_78 = false;
    bool local_79 = false;
    bool local_80 = false;
    bool local_81 = false;
    bool local_82 = false;
    bool local_83 = false;
    bool local_84 = false;
    bool local_85 = false;
    float ctau = 0.0;
    vec3 cc = vec3(0.0);
    int e_1 = 0;
    bool local_86 = false;
    vec3 bc = vec3(0.0);
    float col_t = 0.0;
    CpLit lit_1 = CpLit(vec4(0.0), vec4(0.0), vec2(0.0));
    float veil = 0.0;
    bool local_87 = false;
    bool local_88 = false;
    vec4 B0_1 = vec4(0.0);
    vec4 B1_1 = vec4(0.0);
    vec4 B2_1 = vec4(0.0);
    vec2 S0_1 = vec2(1.0, 0.0);
    vec2 S1_1 = vec2(1.0, 0.0);
    vec2 S2_1 = vec2(1.0, 0.0);
    uint h0_1 = 0u;
    uint h1_1 = 0u;
    uint h2_1 = 0u;
    vec2 lo = vec2(1000000000.0, -1.0);
    int j_4 = 0;
    float w_5 = 0.0;
    vec2 iv = vec2(0.0);
    float t_6 = 0.0;
    float tr_2 = 1.0;
    vec3 acc_3 = vec3(0.0);
    float tmid = 0.0;
    float wmid = 0.0;
    float lc = 1.0;
    int nl_2 = 0;
    int i_17 = 0;
    bool local_89 = false;
    vec4 Bn = vec4(0.0);
    vec2 Sn = vec2(0.0);
    float den = 0.0;
    bool local_90 = false;
    vec3 c_17 = vec3(0.0);
    bool local_91 = false;
    bool local_92 = false;
    float t0_3 = 0.0;
    float t1_2 = 0.0;
    float ylo = 0.0;
    float yhi = 0.0;
    bool local_93 = false;
    float tr_3 = 1.0;
    vec3 acc_4 = vec3(0.0);
    int i_18 = 0;
    bool local_94 = false;
    float den_1 = 0.0;
    vec3 dc = vec3(0.0);
    bool local_95 = false;
    bool local_96 = false;
    float ylo_1 = 0.0;
    float yhi_1 = 0.0;
    float t0_4 = 0.0;
    float t1_3 = 0.0;
    bool local_97 = false;
    int j_5 = 0;
    bool local_98 = false;
    bool local_99 = false;
    bool local_100 = false;
    bool local_101 = false;
    bool local_102 = false;
    bool local_103 = false;
    vec3 glow = vec3(0.0);
    int b_15 = 0;
    bool local_104 = false;
    uint f_9 = 0u;
    uint e_2 = 0u;
    bool local_105 = false;
    bool local_106 = false;
    uint e_3 = 0u;
    float cov = 0.0;
    float vap = 0.0;
    int b_16 = 0;
    bool local_107 = false;
    bool local_108 = false;
    int b_17 = 0;
    bool local_109 = false;
    int e_4 = 0;
    bool local_110 = false;
    bool local_111 = false;
    bool local_112 = false;
    float cov_1 = 0.0;
    float hot_1 = 0.0;
    float smk = 0.0;
    int b_18 = 0;
    bool local_113 = false;
    bool local_114 = false;
    int i_19 = 0;
    CpChunk ch = CpChunk(vec3(0.0), vec3(0.0), 0.0, 0.0);
    bool local_115 = false;
    bool local_116 = false;
    bool local_117 = false;
    bool local_118 = false;
    bool local_119 = false;
    float keep = 1.0;
    float shine = 0.0;
    uint i_20 = 0u;
    uint jj = 0u;
    bool local_120 = false;
    uv_4 = in_1.uv;
    float _e6 = now();
    vec4 _e9 = _group_0_binding_4_fs.camera_position;
    vec3 cam_6 = _e9.xyz;
    float _e11 = intensity_v();
    float _e12 = seed_v();
    uint seed_17 = uint(_e12);
    float _e17 = _group_0_binding_4_fs.view_params.w;
    float _e21 = _group_0_binding_4_fs.resolution.y;
    float px_a = (_e17 / _e21);
    vec2 _e23 = anchor_xz();
    float _e24 = block_y();
    float gy_1 = (_e24 + 1.0);
    vec3 C_4 = (vec3(_e23.x, gy_1, _e23.y) - cam_6);
    float _e35 = _group_0_binding_4_fs.mod_params[3].x;
    float _e40 = _group_0_binding_4_fs.mod_params[3].y;
    float _e45 = _group_0_binding_4_fs.mod_params[3].z;
    vec3 me = (vec3(_e35, _e40, _e45) - cam_6);
    vec4 _e50 = _group_0_binding_4_fs.sun;
    vec3 sun_2 = _e50.xyz;
    float day_2 = clamp(((sun_2.y * 2.5) + 0.35), 0.0, 1.0);
    float sun_up = smoothstep(-0.12, 0.06, sun_2.y);
    float warm = ((1.0 - smoothstep(0.02, 0.4, sun_2.y)) * smoothstep(-0.2, -0.02, sun_2.y));
    float moon = smoothstep(-0.02, -0.2, sun_2.y);
    vec3 L_1 = normalize((((sun_2.y > -0.04) ? sun_2 : -(sun_2)) + vec3(0.0, 0.03, 0.0)));
    int _e88 = cp_n();
    bool have = (_e88 > 0);
    if (have) {
        vec4 _e93 = cp_bomb((_e88 - 1));
        cp_cap = (0.45 * length((me - (C_4 + _e93.xyz)).xz));
    }
    if ((stage == 1u)) {
        vec4 _e108 = _group_0_binding_4_fs.resolution;
        ivec2 full = ivec2(_e108.xy);
        ivec2 q_22 = (ivec2(floor(in_1.position.xy)) * 2);
        ivec2 q1_2 = min((q_22 + ivec2(1)), (full - ivec2(1)));
        vec4 _e130 = _group_0_binding_4_fs.resolution;
        float _e133 = depth_at(((vec2(q_22) + vec2(0.5)) * _e130.zw));
        vec4 _e144 = _group_0_binding_4_fs.resolution;
        float _e147 = depth_at(((vec2(float(q1_2.x), float(q_22.y)) + vec2(0.5)) * _e144.zw));
        vec4 _e158 = _group_0_binding_4_fs.resolution;
        float _e161 = depth_at(((vec2(float(q_22.x), float(q1_2.y)) + vec2(0.5)) * _e158.zw));
        vec4 _e168 = _group_0_binding_4_fs.resolution;
        float _e171 = depth_at(((vec2(q1_2) + vec2(0.5)) * _e168.zw));
        ivec2 hq_2 = ivec2(floor(in_1.position.xy));
        d_9 = ((((hq_2.x + hq_2.y) & 1) == 0) ? max(max(_e133, _e147), max(_e161, _e171)) : min(min(_e133, _e147), min(_e161, _e171)));
        vec4 _e196 = _group_0_binding_4_fs.resolution;
        uv_4 = ((vec2(q_22) + vec2(1.0)) * _e196.zw);
    } else {
        vec2 _e199 = uv_4;
        float _e200 = depth_at(_e199);
        d_9 = _e200;
    }
    float _e201 = d_9;
    bool _e202 = is_sky(_e201);
    vec2 _e203 = uv_4;
    float _e204 = d_9;
    vec3 _e207 = world_offset(_e203, (_e202 ? 0.5 : _e204));
    float scene_len_3 = (!(_e202) ? length(_e207) : 1000000000.0);
    vec2 _e212 = uv_4;
    vec3 _e214 = world_offset(_e212, RAY_DEPTH);
    vec3 rd_10 = normalize(_e214);
    vec2 _e218 = uv_4;
    vec4 _e220 = orbitalSceneLod(_group_0_binding_0_fs, vec2(_e218), 0.0);
    vec3 _e222 = srgb_to_linear(_e220.xyz);
    col = _e222;
    float fade = (1.0 - smoothstep(30.5, CP_LEN, _e6));
    bool loop_init_16 = true;
    while(true) {
        if (!loop_init_16) {
            int _e246 = b_12;
            b_12 = (_e246 + 1);
        }
        loop_init_16 = false;
        int _e239 = b_12;
        if ((_e239 < _e88)) {
        } else {
            break;
        }
        {
            int _e241 = b_12;
            vec4 _e242 = cp_bomb(_e241);
            if ((_e242.w < _e6)) {
                int _e245 = b_12;
                latest_1 = _e245;
            }
        }
    }
    int lastb_1 = (_e88 - 1);
    if ((stage != 1u)) {
        local_69 = !(_e202);
    } else {
        local_69 = false;
    }
    bool _e257 = local_69;
    if (_e257) {
        local_70 = have;
    } else {
        local_70 = false;
    }
    bool _e261 = local_70;
    if (_e261) {
        int _e264 = latest_1;
        local_71 = (_e264 >= 0);
    } else {
        local_71 = false;
    }
    bool _e268 = local_71;
    if (_e268) {
        if ((_e222.y > (_e222.x * 1.1))) {
            local_72 = (_e222.y > (_e222.z * 1.05));
        } else {
            local_72 = false;
        }
        bool green_1 = local_72;
        if (green_1) {
            int _e285 = latest_1;
            b_13 = max((_e285 - 3), 0);
            bool loop_init_17 = true;
            while(true) {
                if (!loop_init_17) {
                    int _e342 = b_13;
                    b_13 = (_e342 + 1);
                }
                loop_init_17 = false;
                int _e291 = b_13;
                int _e292 = latest_1;
                if ((_e291 <= _e292)) {
                } else {
                    break;
                }
                {
                    int _e294 = b_13;
                    vec4 _e295 = cp_bomb(_e294);
                    float a_25 = (_e6 - _e295.w);
                    if ((a_25 > 0.0)) {
                        local_73 = (a_25 < 4.0);
                    } else {
                        local_73 = false;
                    }
                    bool _e305 = local_73;
                    if (_e305) {
                        float rs_3 = length((_e207 - (C_4 + _e295.xyz)).xz);
                        float e_12 = ((CP_V * a_25) - rs_3);
                        float _e314 = gust;
                        int _e333 = b_13;
                        float _e334 = cp_size(_e333);
                        gust = max(_e314, (((exp(-(pow((e_12 / 12.0), 2.0))) + ((0.4 * exp((-(max(e_12, 0.0)) / 40.0))) * step(0.0, e_12))) * _e334) * exp((-(rs_3) / 160.0))));
                    }
                }
            }
            float _e345 = gust;
            if ((_e345 > 0.03)) {
                float _e351 = _group_0_binding_4_fs.resolution.y;
                float _e355 = _group_0_binding_4_fs.view_params.w;
                float fpx0_ = (_e351 / (2.0 * tan((_e355 * 0.5))));
                float _e369 = gust;
                float amp_3 = (min(((0.45 * fpx0_) / max(scene_len_3, 1.0)), 7.0) * min(_e369, 1.4));
                float ph = dot(floor((in_1.position.xy / vec2(6.0))), vec2(0.37, 0.71));
                vec2 off_3 = (vec2(sin(((_e6 * 29.0) + (ph * 5.0))), cos(((_e6 * 23.0) + (ph * 3.0)))) * amp_3);
                vec2 _e399 = uv_4;
                vec4 _e402 = _group_0_binding_4_fs.resolution;
                vec4 _e407 = orbitalSceneLod(_group_0_binding_0_fs, vec2((_e399 + (off_3 * _e402.zw))), 0.0);
                vec3 _e409 = srgb_to_linear(_e407.xyz);
                if ((_e409.y > (_e409.x * 1.1))) {
                    local_74 = (_e409.y > (_e409.z * 1.05));
                } else {
                    local_74 = false;
                }
                bool _e423 = local_74;
                if (_e423) {
                    col = _e409;
                }
            }
        }
    }
    vec4 _e426 = _group_0_binding_4_fs.sky_color;
    vec3 _e428 = srgb_to_linear(_e426.xyz);
    skyl = _e428;
    bool loop_init_18 = true;
    while(true) {
        if (!loop_init_18) {
            int _e458 = s_5;
            s_5 = (_e458 + 1);
        }
        loop_init_18 = false;
        int _e434 = s_5;
        if ((_e434 < 3)) {
        } else {
            break;
        }
        {
            int _e437 = s_5;
            vec2 su = vec2((0.2 + (0.3 * float(_e437))), 0.04);
            float _e445 = depth_at(su);
            bool _e446 = is_sky(_e445);
            if (_e446) {
                vec3 _e447 = skyl;
                vec4 _e451 = orbitalSceneLod(_group_0_binding_0_fs, vec2(su), 0.0);
                vec3 _e453 = srgb_to_linear(_e451.xyz);
                skyl = (_e447 + _e453);
                float _e455 = nsk;
                nsk = (_e455 + 1.0);
            }
        }
    }
    vec3 _e461 = skyl;
    float _e462 = nsk;
    skyl = (_e461 / vec3(_e462));
    vec3 _e469 = skyl;
    vec3 amb_1 = mix(vec3(0.03, 0.035, 0.05), ((_e469 * 0.85) + vec3(0.04)), day_2);
    vec3 sunc = ((mix(vec3(1.35, 1.24, 1.06), mix(vec3(1.5, 0.68, 0.3), vec3(1.3, 0.38, 0.14), smoothstep(0.0, -0.1, sun_2.y)), warm) * sun_up) + (vec3(0.07, 0.09, 0.14) * moon));
    vec4 _e503 = _group_0_binding_4_fs.fog_color;
    vec3 _e505 = srgb_to_linear(_e503.xyz);
    vec3 _e510 = skyl;
    vec3 haze_c = mix(vec3(0.02, 0.025, 0.04), (_e510 * 1.05), day_2);
    vec3 fire_c = vec3(3.2, 1.55, 0.5);
    if ((stage != 1u)) {
        local_75 = have;
    } else {
        local_75 = false;
    }
    bool _e523 = local_75;
    if (_e523) {
        int _e526 = latest_1;
        local_76 = (_e526 >= 0);
    } else {
        local_76 = false;
    }
    bool _e530 = local_76;
    if (_e530) {
        int _e531 = latest_1;
        b_14 = max((_e531 - 9), 0);
        bool loop_init_19 = true;
        while(true) {
            if (!loop_init_19) {
                int _e783 = b_14;
                b_14 = (_e783 + 1);
            }
            loop_init_19 = false;
            int _e537 = b_14;
            int _e538 = latest_1;
            if ((_e537 <= _e538)) {
            } else {
                break;
            }
            {
                int _e540 = b_14;
                vec4 _e541 = cp_bomb(_e540);
                float a_26 = (_e6 - _e541.w);
                if (!((a_26 <= 0.0))) {
                    local_77 = (a_26 > 16.0);
                } else {
                    local_77 = true;
                }
                bool _e552 = local_77;
                if (_e552) {
                    continue;
                }
                int _e553 = b_14;
                float _e554 = cp_size(_e553);
                int _e555 = b_14;
                bool big_3 = (_e555 == lastb_1);
                float flash = (((exp((-(a_26) / 0.12)) + (0.3 * exp((-(a_26) / 0.7)))) * _e554) * (big_3 ? 2.2 : 1.0));
                vec3 Pf = ((C_4 + _e541.xyz) + vec3(0.0, ((big_3 ? 12.0 : 4.0) * _e554), 0.0));
                float df = length(Pf);
                float cth = dot(rd_10, (Pf / vec3(df)));
                float th_1 = sqrt(max((2.0 * (1.0 - cth)), 0.0));
                vec3 _e594 = col;
                col = (_e594 + (((fire_c * flash) * ((0.1 / (1.0 + pow((th_1 / 0.03), 2.0))) + (0.02 * exp((-(th_1) / 0.35))))) * _e11));
                if (!(_e202)) {
                    float dl = length((_e207 - Pf));
                    vec3 _e617 = col;
                    col = (_e617 + (((((_e222 * fire_c) * flash) * 2.0) / vec3((1.0 + pow((dl / ((big_3 ? 70.0 : 32.0) * _e554)), 2.0)))) * _e11));
                    if (big_3) {
                        local_78 = (a_26 < 1.6);
                    } else {
                        local_78 = false;
                    }
                    bool _e640 = local_78;
                    if (_e640) {
                        float rs_4 = length((_e207 - (C_4 + _e541.xyz)).xz);
                        float e_13 = ((CP_V * a_26) - rs_4);
                        float bandw = (((smoothstep(-3.0, 4.0, e_13) * exp((-(max(e_13, 0.0)) / 45.0))) * exp((-(a_26) / 0.55))) * smoothstep(20.0, 60.0, rs_4));
                        vec3 _e668 = col;
                        col = mix(_e668, (vec3(0.95, 0.96, 1.0) * ((sunc * 0.75) + (amb_1 * 0.8))), (clamp((0.5 * bandw), 0.0, 1.0) * _e11));
                    }
                    float rc_1 = length((_e207 - (C_4 + _e541.xyz)).xz);
                    float crr = ((big_3 ? 21.0 : 12.5) * _e554);
                    float cdp = ((big_3 ? 10.6 : 8.0) * _e554);
                    if ((rc_1 < (crr * 1.1))) {
                        local_79 = (abs(((_e207.y - (C_4.y + _e541.y)) + (0.5 * cdp))) < ((0.5 * cdp) + 3.0));
                    } else {
                        local_79 = false;
                    }
                    bool _e717 = local_79;
                    if (_e717) {
                        vec3 w_14 = (_e207 + cam_6);
                        int _e723 = b_14;
                        float _e728 = gnoise3_(vec3((w_14.xz / vec2(1.7)), (float(_e723) * 3.1)));
                        int _e736 = b_14;
                        float _e741 = gnoise3_(vec3((w_14.xz / vec2(4.0)), (3.0 + float(_e736))));
                        float cr_1 = (smoothstep(0.56, 0.8, _e728) + (0.35 * smoothstep(0.45, 0.75, _e741)));
                        float cool = exp((-(a_26) / 3.5));
                        vec3 tc_2 = mix(vec3(0.8, 0.1, 0.02), vec3(3.0, 1.35, 0.3), cool);
                        vec3 _e761 = col;
                        col = (_e761 + ((((((tc_2 * cr_1) * smoothstep(crr, (crr * 0.35), rc_1)) * (0.12 + (0.88 * cool))) * smoothstep(0.0, 0.3, a_26)) * exp((-(a_26) / 9.0))) * _e11));
                    }
                }
            }
        }
    }
    if ((stage != 1u)) {
        local_80 = !(_e202);
    } else {
        local_80 = false;
    }
    bool _e792 = local_80;
    if (_e792) {
        local_81 = have;
    } else {
        local_81 = false;
    }
    bool _e796 = local_81;
    if (_e796) {
        int _e799 = latest_1;
        local_82 = (_e799 == lastb_1);
    } else {
        local_82 = false;
    }
    bool _e802 = local_82;
    if (_e802) {
        local_83 = (L_1.y > 0.05);
    } else {
        local_83 = false;
    }
    bool _e809 = local_83;
    if (_e809) {
        float _e816 = _group_0_binding_4_fs.mod_params[3].w;
        local_84 = (_e816 < 0.5);
    } else {
        local_84 = false;
    }
    bool _e820 = local_84;
    if (_e820) {
        vec4 _e821 = cp_bomb(lastb_1);
        float a_27 = (_e6 - _e821.w);
        float _e824 = cp_size(lastb_1);
        vec3 _e825 = cp_body_dim(a_27, _e824);
        vec3 _e835 = cp_wind();
        vec3 mid_1 = ((((C_4 + _e821.xyz) + vec3(0.0, (0.5 * _e825.y), 0.0)) + (_e835 * (0.4 * a_27))) - _e207);
        float along_1 = max(dot(mid_1, L_1), 0.0);
        float off_4 = length((mid_1 - (L_1 * along_1)));
        float thin = (1.0 - smoothstep(16.0, 30.0, a_27));
        float sh = ((smoothstep((_e825.x * 1.1), (_e825.x * 0.45), off_4) * smoothstep(0.2, 1.0, a_27)) * thin);
        vec3 _e864 = col;
        col = (_e864 * (1.0 - ((((0.55 * sh) * sun_up) * _e11) * fade)));
    }
    if ((stage != 1u)) {
        local_85 = have;
    } else {
        local_85 = false;
    }
    bool _e878 = local_85;
    if (_e878) {
        vec2 _e879 = cp_dir();
        float _e881 = cp_w(10u);
        float vb = max(_e881, 1.0);
        float _e884 = cp_plane_along(_e6);
        float _e888 = cp_w(14u);
        float _e889 = cp_plane_along(_e888);
        float sfrom = max((_e884 - 2600.0), _e889);
        vec3 dir_3 = vec3(_e879.x, 0.0, _e879.y);
        vec3 side = vec3(-(_e879.y), 0.0, _e879.x);
        bool loop_init_20 = true;
        while(true) {
            if (!loop_init_20) {
                int _e1045 = e_1;
                e_1 = (_e1045 + 1);
            }
            loop_init_20 = false;
            int _e907 = e_1;
            if ((_e907 < 4)) {
            } else {
                break;
            }
            {
                int _e910 = e_1;
                int _e916 = e_1;
                int _e922 = e_1;
                float eo = ((_e922 < 2) ? ((_e916 == 1) ? -9.0 : -16.0) : ((_e910 == 3) ? 16.0 : 9.0));
                float _e927 = cp_w(8u);
                float _e930 = cp_w(9u);
                vec3 o_6 = ((C_4 + vec3(_e927, 633.0, _e930)) + (side * eo));
                vec3 pa_1 = (o_6 + (dir_3 * sfrom));
                vec3 pb_1 = (o_6 + (dir_3 * max(((_e884 - 14.0) - (0.25 * vb)), (sfrom + 1.0))));
                vec3 _e947 = ray_seg(rd_10, pa_1, pb_1);
                if ((_e947.y > scene_len_3)) {
                    continue;
                }
                float span = max((((_e884 - 14.0) - (0.25 * vb)) - sfrom), 1.0);
                float age = ((((1.0 - _e947.z) * span) / vb) + 0.25);
                float wdt = ((0.9 + (0.9 * sqrt(age))) + ((_e947.y * px_a) * 0.6));
                float sl = (_e884 - ((1.0 - _e947.z) * span));
                int _e982 = e_1;
                float _e989 = gnoise3_(vec3((sl / 24.0), (float(_e982) * 7.0), (age * 0.02)));
                float brk = clamp((((_e989 - 0.08) - (0.35 * smoothstep(8.0, 40.0, age))) * 2.5), 0.0, 1.0);
                float dens_1 = ((((exp(-(pow((_e947.x / wdt), 2.0))) * min(((0.9 + (0.9 * sqrt(age))) / wdt), 1.0)) * brk) * exp((-(age) / 28.0))) * smoothstep(0.0, 1.0, age));
                float _e1026 = ctau;
                ctau = (_e1026 + (dens_1 * 0.35));
                vec3 _e1030 = cc;
                cc = (_e1030 + ((dens_1 * 0.35) * (vec3(0.92, 0.93, 0.95) * ((sunc * 0.8) + (amb_1 * 0.9)))));
            }
        }
        float _e1048 = ctau;
        if ((_e1048 > 0.0)) {
            float _e1051 = ctau;
            float al_2 = (((1.0 - exp(-(_e1051))) * _e11) * fade);
            vec3 _e1058 = col;
            vec3 _e1059 = cc;
            float _e1060 = ctau;
            col = mix(_e1058, mix((_e1059 / vec3(_e1060)), haze_c, 0.35), al_2);
        }
        if ((rd_10.y > 0.001)) {
            local_86 = ((C_4.y + CP_HB) > 0.0);
        } else {
            local_86 = false;
        }
        bool _e1077 = local_86;
        if (_e1077) {
            float tp_1 = ((C_4.y + CP_HB) / rd_10.y);
            if ((tp_1 < scene_len_3)) {
                float _e1086 = cp_w(8u);
                float _e1089 = cp_w(9u);
                vec3 hp = ((rd_10 * tp_1) - ((C_4 + vec3(_e1086, CP_HB, _e1089)) + (dir_3 * _e884)));
                float al_3 = dot(hp.xz, _e879);
                float ax_2 = abs(dot(hp.xz, vec2(-(_e879.y), _e879.x)));
                float fus = max((abs((al_3 + 2.0)) - 24.0), (ax_2 - (1.8 * (1.0 - (0.5 * smoothstep(14.0, 26.0, abs((al_3 + 2.0))))))));
                float wing = max((abs((al_3 - (4.0 - (0.62 * ax_2)))) - mix(9.0, 2.6, clamp((ax_2 / 28.0), 0.0, 1.0))), (ax_2 - 28.0));
                float tail = max((abs((al_3 - (-22.0 - (0.55 * ax_2)))) - mix(3.2, 1.2, clamp((ax_2 / 9.0), 0.0, 1.0))), (ax_2 - 9.0));
                float pod1_ = (length((vec2((al_3 - 0.42), (ax_2 - 9.0)) / vec2(3.2, 0.9))) - 1.0);
                float pod2_ = (length((vec2((al_3 - -3.92), (ax_2 - 16.0)) / vec2(3.2, 0.9))) - 1.0);
                float sd = min(min(fus, wing), min(tail, (min(pod1_, pod2_) * 0.9)));
                float fpx = max((tp_1 * px_a), 0.05);
                float cov_2 = clamp((0.5 - (sd / fpx)), 0.0, 1.0);
                if ((cov_2 > 0.0)) {
                    float _e1195 = cp_w(14u);
                    float _e1197 = cp_w(14u);
                    vec4 _e1201 = cp_bomb(lastb_1);
                    vec4 _e1205 = cp_bomb(lastb_1);
                    float showb = (smoothstep(_e1195, (_e1197 + 2.0), _e6) * (1.0 - smoothstep((_e1201.w - 1.0), (_e1205.w + 2.5), _e6)));
                    float glint_1 = (pow(clamp(dot(reflect(rd_10, vec3(0.0, -1.0, 0.0)), L_1), 0.0, 1.0), 30.0) * 2.0);
                    bc = ((vec3(0.07, 0.075, 0.085) * ((amb_1 * 1.3) + (sunc * 0.15))) + ((sunc * glint_1) * 0.4));
                    vec3 _e1239 = bc;
                    bc = mix(_e1239, haze_c, clamp((((1.0 - exp((-(tp_1) / 1500.0))) * 0.85) + 0.04), 0.0, 1.0));
                    vec3 _e1252 = col;
                    vec3 _e1253 = bc;
                    col = mix(_e1252, _e1253, (((cov_2 * showb) * _e11) * fade));
                }
            }
        }
    }
    if ((stage == 2u)) {
        vec3 _e1260 = col;
        col = ((_e1260 * up_1.w) + up_1.xyz);
    }
    col_t = ((stage == 2u) ? up_t : 1000000000.0);
    if ((stage != 2u)) {
        int _e1273 = latest_1;
        CpLit _e1274 = cp_lights(C_4, _e6, _e1273, lastb_1);
        lit_1 = _e1274;
    }
    veil = ((stage == 2u) ? up_1.w : 1.0);
    if ((stage != 2u)) {
        local_87 = have;
    } else {
        local_87 = false;
    }
    bool _e1286 = local_87;
    if (_e1286) {
        int _e1289 = latest_1;
        local_88 = (_e1289 >= 0);
    } else {
        local_88 = false;
    }
    bool _e1293 = local_88;
    if (_e1293) {
        bool loop_init_21 = true;
        while(true) {
            if (!loop_init_21) {
                int _e1480 = j_4;
                j_4 = (_e1480 + 1);
            }
            loop_init_21 = false;
            int _e1327 = j_4;
            if ((_e1327 < 3)) {
            } else {
                break;
            }
            {
                int _e1330 = latest_1;
                int _e1331 = j_4;
                int b_28 = (_e1330 - _e1331);
                if ((b_28 < 0)) {
                    continue;
                }
                vec4 _e1335 = cp_bomb(b_28);
                float a_28 = (_e6 - _e1335.w);
                float _e1338 = cp_size(b_28);
                w_5 = 1.0;
                if (((b_28 + 3) < _e88)) {
                    vec4 _e1346 = cp_bomb((b_28 + 3));
                    float until = (_e1346.w - _e1335.w);
                    w_5 = (1.0 - smoothstep((until - 1.6), (until - 0.05), a_28));
                }
                float _e1357 = w_5;
                w_5 = (_e1357 * (1.0 - ((b_28 == lastb_1) ? smoothstep(24.0, 34.0, a_28) : smoothstep(15.0, 28.0, a_28))));
                float _e1369 = w_5;
                if ((_e1369 <= 0.0)) {
                    continue;
                }
                vec4 Bv = vec4((C_4 + _e1335.xyz), a_28);
                float _e1375 = w_5;
                vec2 Sv = vec2(_e1338, _e1375);
                float _e1384 = cp_w(((CP_B + (CP_BW * uint(b_28))) + 6u));
                uint hv_3 = (uint(_e1384) + (seed_17 * 7u));
                vec3 _e1389 = cp_body_dim(a_28, _e1338);
                vec3 _e1391 = cp_wind();
                vec2 _e1414 = cp_sphere(rd_10, ((Bv.xyz + (_e1391 * (0.4 * a_28))) + vec3(0.0, (0.4 * _e1389.y), 0.0)), (max((_e1389.x * 1.45), ((_e1389.y * 1.2) + _e1389.z)) + 16.0));
                iv = _e1414;
                if ((b_28 == lastb_1)) {
                    cp_final_prep(a_28, _e1338, hv_3);
                    vec3 _e1417 = cp_wind();
                    vec3 wdir = ((length(_e1417) > 0.05) ? (_e1417 / vec3(max(length(_e1417), 0.0001))) : vec3(1.0, 0.0, 0.0));
                    vec2 _e1457 = cp_sphere(rd_10, ((Bv.xyz + vec3(0.0, (0.45 * _e1389.y), 0.0)) + (wdir * (0.5 * _e1389.z))), ((max((_e1389.x * 1.6), (0.65 * _e1389.y)) + (0.6 * _e1389.z)) + 30.0));
                    iv = _e1457;
                }
                float _e1459 = iv.y;
                float _e1461 = iv.x;
                if ((_e1459 > _e1461)) {
                    float _e1464 = lo.x;
                    float _e1466 = iv.x;
                    float _e1469 = lo.y;
                    float _e1471 = iv.y;
                    lo = vec2(min(_e1464, _e1466), max(_e1469, _e1471));
                }
                int _e1474 = j_4;
                if ((_e1474 == 0)) {
                    B0_1 = Bv;
                    S0_1 = Sv;
                    h0_1 = hv_3;
                } else {
                    int _e1477 = j_4;
                    if ((_e1477 == 1)) {
                        B1_1 = Bv;
                        S1_1 = Sv;
                        h1_1 = hv_3;
                    } else {
                        B2_1 = Bv;
                        S2_1 = Sv;
                        h2_1 = hv_3;
                    }
                }
            }
        }
        float _e1484 = lo.y;
        float t1_4 = min(_e1484, scene_len_3);
        float _e1487 = lo.x;
        if ((t1_4 > _e1487)) {
            float _e1490 = lo.x;
            t_6 = _e1490;
            float _e1507 = ign((in_1.position.xy + vec2((fract((_e6 * 7.0)) * 37.0), 0.0)));
            float ph_1 = (0.8 + ((0.5 + (1.6 * warm)) * pow(clamp(dot(rd_10, L_1), 0.0, 1.0), 5.0)));
            bool loop_init_22 = true;
            while(true) {
                if (!loop_init_22) {
                    int _e1972 = i_17;
                    i_17 = (_e1972 + 1);
                }
                loop_init_22 = false;
                int _e1529 = i_17;
                if ((_e1529 < 64)) {
                } else {
                    break;
                }
                {
                    float _e1532 = t_6;
                    if (!((_e1532 > t1_4))) {
                        float _e1537 = tr_2;
                        local_89 = (_e1537 < 0.04);
                    } else {
                        local_89 = true;
                    }
                    bool _e1541 = local_89;
                    if (_e1541) {
                        break;
                    }
                    float _e1542 = t_6;
                    vec3 p_31 = (rd_10 * _e1542);
                    vec4 _e1544 = B0_1;
                    vec2 _e1545 = S0_1;
                    uint _e1546 = h0_1;
                    vec4 _e1547 = B1_1;
                    vec2 _e1548 = S1_1;
                    uint _e1549 = h1_1;
                    vec4 _e1550 = B2_1;
                    vec2 _e1551 = S2_1;
                    uint _e1552 = h2_1;
                    vec2 _e1553 = cp_bodies(p_31, _e1544, _e1545, _e1546, _e1547, _e1548, _e1549, _e1550, _e1551, _e1552);
                    if ((_e1553.x > 32.0)) {
                        float _e1557 = t_6;
                        t_6 = ((_e1557 + _e1553.x) - 27.0);
                        continue;
                    }
                    vec4 _e1562 = B0_1;
                    Bn = _e1562;
                    vec2 _e1564 = S0_1;
                    Sn = _e1564;
                    if ((_e1553.y > 1.5)) {
                        vec4 _e1569 = B2_1;
                        Bn = _e1569;
                        vec2 _e1570 = S2_1;
                        Sn = _e1570;
                    } else {
                        if ((_e1553.y > 0.5)) {
                            vec4 _e1574 = B1_1;
                            Bn = _e1574;
                            vec2 _e1575 = S1_1;
                            Sn = _e1575;
                        }
                    }
                    float a_29 = Bn.w;
                    float _e1579 = Sn.x;
                    float lsc = ((_e1579 > 1.4) ? 1.9 : 1.0);
                    float _e1587 = t_6;
                    float st = (max((1.6 * lsc), (_e1587 * 0.006)) * (0.75 + (0.5 * _e1507)));
                    vec3 _e1598 = cp_lumps(p_31, _e1553.x, a_29, true, lsc);
                    float _e1603 = Sn.x;
                    float fsoft = ((_e1603 > 1.4) ? smoothstep(14.0, 26.0, a_29) : 0.0);
                    float ramp = clamp((-(_e1598.x) / ((1.2 + (3.0 * smoothstep(1.0, 6.0, a_29))) + (14.0 * fsoft))), 0.0, 1.0);
                    float _e1633 = Sn.y;
                    den = ((ramp * mix(clamp((0.2 + (1.6 * _e1598.z)), 0.0, 1.0), 1.0, (ramp * ramp))) * _e1633);
                    float _e1636 = den;
                    if ((_e1636 > 0.002)) {
                        float _e1639 = tr_2;
                        if (!((_e1639 > 0.3))) {
                            int _e1645 = nl_2;
                            local_90 = (_e1645 == 0);
                        } else {
                            local_90 = true;
                        }
                        bool _e1649 = local_90;
                        if (_e1649) {
                            vec4 _e1653 = B0_1;
                            vec2 _e1654 = S0_1;
                            uint _e1655 = h0_1;
                            vec4 _e1656 = B1_1;
                            vec2 _e1657 = S1_1;
                            uint _e1658 = h1_1;
                            vec4 _e1659 = B2_1;
                            vec2 _e1660 = S2_1;
                            uint _e1661 = h2_1;
                            vec2 _e1662 = cp_bodies((p_31 + (L_1 * 7.0)), _e1653, _e1654, _e1655, _e1656, _e1657, _e1658, _e1659, _e1660, _e1661);
                            float s1_1 = clamp(((5.0 - _e1662.x) / 14.0), 0.0, 1.0);
                            vec4 _e1672 = B0_1;
                            vec2 _e1673 = S0_1;
                            uint _e1674 = h0_1;
                            vec4 _e1675 = B1_1;
                            vec2 _e1676 = S1_1;
                            uint _e1677 = h1_1;
                            vec4 _e1678 = B2_1;
                            vec2 _e1679 = S2_1;
                            uint _e1680 = h2_1;
                            vec2 _e1681 = cp_bodies((p_31 + (L_1 * 20.0)), _e1672, _e1673, _e1674, _e1675, _e1676, _e1677, _e1678, _e1679, _e1680);
                            float s2_ = clamp(((4.0 - _e1681.x) / 20.0), 0.0, 1.0);
                            lc = exp((-(((s1_1 * 9.0) + (s2_ * 14.0))) * 0.3));
                        }
                        int _e1697 = nl_2;
                        nl_2 = (_e1697 + 1);
                        float _e1702 = Bn.y;
                        float _e1705 = Sn.x;
                        vec3 _e1706 = cp_body_dim(a_29, _e1705);
                        float hy_1 = clamp(((p_31.y - _e1702) / max((_e1706.y * 1.3), 1.0)), 0.0, 1.0);
                        float ao = (0.6 + (0.4 * _e1598.y));
                        float young = exp((-(a_29) / 3.0));
                        vec3 alb = (mix(vec3(0.45, 0.4, 0.33), vec3(0.16, 0.14, 0.125), (young * (0.5 + (0.5 * hy_1)))) * (0.9 + (0.2 * (_e1598.z - 0.5))));
                        vec3 _e1745 = skyl;
                        vec3 _e1746 = skyl;
                        vec3 skyg = (mix(mix(_e1745, vec3(dot(_e1746, vec3(0.2126, 0.7152, 0.0722))), 0.45), _e505, 0.15) * (1.0 - (0.35 * warm)));
                        float _e1787 = lc;
                        c_17 = (alb * (((skyg * ((0.5 * ao) * (0.4 + (0.6 * hy_1)))) + (((vec3(0.2, 0.17, 0.13) * day_2) * ao) * (1.0 - (0.6 * warm)))) + ((sunc * vec3(0.95, 0.85, 0.72)) * (((1.05 * _e1787) * clamp((0.25 + (0.75 * _e1598.y)), 0.0, 1.0)) * ph_1))));
                        float _e1806 = Sn.x;
                        float core_2 = exp((min(_e1553.x, 0.0) / (6.0 * _e1806)));
                        float _e1817 = Bn.y;
                        float _e1823 = Sn.x;
                        float fire = ((exp((-(a_29) / 0.2)) * exp((-(max((p_31.y - _e1817), 0.0)) / ((6.0 * _e1823) + (14.0 * a_29))))) * core_2);
                        vec3 _e1833 = c_17;
                        c_17 = ((_e1833 * (1.0 - clamp((fire * 2.0), 0.0, 1.0))) + ((vec3(3.4, 1.3, 0.25) * (0.55 + (0.6 * _e1598.y))) * clamp((fire * 1.7), 0.0, 1.0)));
                        vec3 _e1855 = c_17;
                        float _e1867 = Bn.y;
                        float _e1873 = Sn.x;
                        c_17 = (_e1855 + (((vec3(1.2, 0.4, 0.08) * exp((-(a_29) / 0.35))) * exp((-(max((p_31.y - _e1867), 0.0)) / (4.0 * _e1873)))) * 0.4));
                        vec3 _e1882 = c_17;
                        CpLit _e1883 = lit_1;
                        vec3 _e1884 = cp_lit_at(_e1883, p_31);
                        c_17 = (_e1882 + ((_e1884 * (0.35 + (0.65 * (1.0 - _e1598.y)))) * 0.35));
                        float _e1897 = Sn.x;
                        float _e1900 = cp_burn(a_29, (_e1897 > 1.4));
                        vec3 _e1901 = c_17;
                        float _e1909 = Bn.y;
                        float _e1915 = Sn.x;
                        c_17 = (_e1901 + ((((vec3(1.5, 0.55, 0.12) * _e1900) * exp((-(max((p_31.y - _e1909), 0.0)) / (2.5 * _e1915)))) * (0.3 + (0.4 * (1.0 - _e1598.y)))) * 0.1));
                        float _e1932 = den;
                        float ext = ((_e1932 * 0.55) * st);
                        float al_4 = (1.0 - exp(-(ext)));
                        vec3 _e1940 = acc_3;
                        float _e1941 = tr_2;
                        vec3 _e1943 = c_17;
                        acc_3 = (_e1940 + ((_e1941 * al_4) * _e1943));
                        float _e1946 = tmid;
                        float _e1947 = tr_2;
                        float _e1949 = t_6;
                        tmid = (_e1946 + ((_e1947 * al_4) * _e1949));
                        float _e1952 = wmid;
                        float _e1953 = tr_2;
                        wmid = (_e1952 + (_e1953 * al_4));
                        float _e1956 = tr_2;
                        tr_2 = (_e1956 * (1.0 - al_4));
                    }
                    float _e1960 = t_6;
                    t_6 = (_e1960 + ((_e1598.x > 0.0) ? max((0.55 * _e1598.x), (0.35 * st)) : st));
                }
            }
            float _e1975 = tr_2;
            if ((_e1975 < 0.999)) {
                float _e1978 = tmid;
                float _e1979 = wmid;
                float dist = (_e1978 / max(_e1979, 0.0001));
                float _e1983 = tr_2;
                if ((_e1983 < 0.5)) {
                    col_t = dist;
                }
                float ap_1 = (1.0 - exp((-(dist) / 2600.0)));
                vec3 _e1992 = acc_3;
                float _e1993 = tr_2;
                vec3 ccol = mix((_e1992 / vec3(max((1.0 - _e1993), 0.0001))), haze_c, (ap_1 * 0.8));
                float _e2003 = veil;
                float _e2004 = tr_2;
                veil = (_e2003 * (1.0 - (((1.0 - _e2004) * _e11) * fade)));
                if ((stage == 0u)) {
                    vec3 _e2014 = col;
                    float _e2015 = tr_2;
                    col = mix(_e2014, ccol, (((1.0 - _e2015) * _e11) * fade));
                } else {
                    float _e2021 = tr_2;
                    cp_over(hc, ccol, (((1.0 - _e2021) * _e11) * fade));
                }
            }
        }
    }
    if ((stage != 2u)) {
        local_91 = have;
    } else {
        local_91 = false;
    }
    bool _e2031 = local_91;
    if (_e2031) {
        int _e2034 = latest_1;
        local_92 = (_e2034 >= 0);
    } else {
        local_92 = false;
    }
    bool _e2038 = local_92;
    if (_e2038) {
        vec2 _e2039 = cp_dir();
        vec2 side2_ = vec2(-(_e2039.y), _e2039.x);
        float _e2045 = cp_w(6u);
        float a0_ = (_e2045 - 120.0);
        float _e2049 = cp_w(7u);
        float a1_ = (_e2049 + 175.0);
        vec2 o2_ = -(C_4.xz);
        vec2 ra = vec2(dot(rd_10.xz, _e2039), dot(rd_10.xz, side2_));
        vec2 oa_2 = vec2(dot(o2_, _e2039), dot(o2_, side2_));
        vec2 inv_1 = (vec2(1.0) / mix(ra, vec2(1e-6), lessThan(abs(ra), vec2(1e-6))));
        vec2 ta_3 = ((vec2(a0_, -(175.0)) - oa_2) * inv_1);
        vec2 tb_1 = ((vec2(a1_, 175.0) - oa_2) * inv_1);
        t0_3 = max(max(min(ta_3.x, tb_1.x), min(ta_3.y, tb_1.y)), 0.0);
        float _e2097 = col_t;
        t1_2 = min(min(max(ta_3.x, tb_1.x), max(ta_3.y, tb_1.y)), min(min(scene_len_3, _e2097), 1800.0));
        ylo = (min(C_4.y, me.y) - 6.0);
        yhi = (max(C_4.y, me.y) + 40.0);
        float _e2116 = cp_w(CP_HF);
        if ((_e2116 > 1.0)) {
            float _e2119 = ylo;
            float _e2122 = cp_w(1026u);
            ylo = min(_e2119, ((C_4.y + _e2122) - 6.0));
            float _e2127 = yhi;
            float _e2130 = cp_w(1027u);
            yhi = max(_e2127, ((C_4.y + _e2130) + 40.0));
        }
        if ((abs(rd_10.y) > 1e-5)) {
            float _e2139 = ylo;
            float ya_2 = (_e2139 / rd_10.y);
            float _e2142 = yhi;
            float yb_1 = (_e2142 / rd_10.y);
            float _e2145 = t0_3;
            t0_3 = max(_e2145, min(ya_2, yb_1));
            float _e2148 = t1_2;
            t1_2 = min(_e2148, max(ya_2, yb_1));
        } else {
            float _e2151 = ylo;
            if (!((_e2151 > 0.0))) {
                float _e2157 = yhi;
                local_93 = (_e2157 < 0.0);
            } else {
                local_93 = true;
            }
            bool _e2161 = local_93;
            if (_e2161) {
                t1_2 = -1.0;
            }
        }
        float _e2163 = t1_2;
        float _e2164 = t0_3;
        if ((_e2163 > _e2164)) {
            float _e2182 = ign((in_1.position.xy + vec2(0.0, (fract((_e6 * 5.0)) * 53.0))));
            bool loop_init_23 = true;
            while(true) {
                if (!loop_init_23) {
                    int _e2355 = i_18;
                    i_18 = (_e2355 + 1);
                }
                loop_init_23 = false;
                int _e2185 = i_18;
                if ((_e2185 < 22)) {
                } else {
                    break;
                }
                {
                    int _e2187 = i_18;
                    float u0_1 = ((float(_e2187) + _e2182) / float(22));
                    int _e2192 = i_18;
                    float u1_1 = (((float(_e2192) + _e2182) + 1.0) / float(22));
                    float _e2199 = t0_3;
                    float _e2200 = t1_2;
                    float _e2201 = t0_3;
                    float t_10 = (_e2199 + (((_e2200 - _e2201) * u0_1) * u0_1));
                    float _e2206 = t1_2;
                    float _e2207 = t0_3;
                    float dt_4 = ((_e2206 - _e2207) * ((u1_1 * u1_1) - (u0_1 * u0_1)));
                    vec3 p_32 = (rd_10 * t_10);
                    vec3 q_23 = (p_32 - C_4);
                    float _e2217 = cp_land(q_23.xz);
                    float h_11 = (q_23.y - _e2217);
                    if (!((h_11 > 60.0))) {
                        local_94 = (h_11 < -4.0);
                    } else {
                        local_94 = true;
                    }
                    bool _e2227 = local_94;
                    if (_e2227) {
                        continue;
                    }
                    vec2 _e2228 = cp_dust(q_23, h_11, _e6, _e88);
                    if ((_e2228.x <= 0.0)) {
                        continue;
                    }
                    vec3 w_15 = (p_32 + cam_6);
                    float _e2244 = gnoise3_(((w_15 * vec3(0.11111111, 0.16666667, 0.11111111)) + vec3(0.0, (-0.9 * _e6), 0.0)));
                    float _e2253 = gnoise3_(((w_15 * 0.029411765) + vec3(0.0, (-0.25 * _e6), 9.0)));
                    float hw_2 = ((_e2228.y * (0.45 + (1.1 * _e2244))) * (0.6 + (0.8 * _e2253)));
                    float upw = (smoothstep(hw_2, (hw_2 * 0.3), h_11) * smoothstep(-4.0, 0.0, h_11));
                    den_1 = (((_e2228.x * clamp(((1.5 * _e2244) + 0.15), 0.0, 1.0)) * (0.35 + (1.3 * _e2253))) * upw);
                    float _e2286 = den_1;
                    den_1 = ((_e2286 * smoothstep(4.0, 45.0, t_10)) * 0.16);
                    float _e2293 = den_1;
                    if ((_e2293 <= 0.0005)) {
                        continue;
                    }
                    float _e2296 = den_1;
                    float al_5 = (1.0 - exp((-(_e2296) * dt_4)));
                    float lo_4 = ((0.45 + (0.55 * clamp((h_11 / 8.0), 0.0, 1.0))) * (0.55 + (0.7 * _e2244)));
                    dc = (vec3(0.6, 0.53, 0.42) * (((sunc * 0.7) * lo_4) + (amb_1 * 0.6)));
                    vec3 _e2326 = dc;
                    CpLit _e2327 = lit_1;
                    vec3 _e2328 = cp_lit_at(_e2327, p_32);
                    dc = (_e2326 + (_e2328 * 0.3));
                    vec3 _e2332 = dc;
                    dc = mix(_e2332, haze_c, ((1.0 - exp((-(t_10) / 2600.0))) * 0.7));
                    vec3 _e2342 = acc_4;
                    float _e2343 = tr_3;
                    vec3 _e2345 = dc;
                    acc_4 = (_e2342 + ((_e2343 * al_5) * _e2345));
                    float _e2348 = tr_3;
                    tr_3 = (_e2348 * (1.0 - al_5));
                    float _e2352 = tr_3;
                    if ((_e2352 < 0.02)) {
                        break;
                    }
                }
            }
            float kf = (_e11 * fade);
            float _e2359 = veil;
            float _e2362 = tr_3;
            veil = (_e2359 * ((1.0 - kf) + (kf * _e2362)));
            if ((stage == 0u)) {
                vec3 _e2368 = col;
                vec3 _e2369 = col;
                float _e2370 = tr_3;
                vec3 _e2372 = acc_4;
                col = mix(_e2368, ((_e2369 * _e2370) + _e2372), kf);
            } else {
                vec4 _e2375 = hc;
                float _e2379 = tr_3;
                vec3 _e2383 = acc_4;
                float _e2387 = hc.w;
                float _e2390 = tr_3;
                hc = vec4(((_e2375.xyz * ((1.0 - kf) + (kf * _e2379))) + (_e2383 * kf)), (_e2387 * ((1.0 - kf) + (kf * _e2390))));
            }
        }
    }
    if ((stage != 2u)) {
        local_95 = have;
    } else {
        local_95 = false;
    }
    bool _e2400 = local_95;
    if (_e2400) {
        int _e2403 = latest_1;
        local_96 = (_e2403 >= 0);
    } else {
        local_96 = false;
    }
    bool _e2407 = local_96;
    if (_e2407) {
        ylo_1 = (min(C_4.y, me.y) - 6.0);
        yhi_1 = (max(C_4.y, me.y) + 45.0);
        float _e2421 = cp_w(CP_HF);
        if ((_e2421 > 1.0)) {
            float _e2424 = ylo_1;
            float _e2427 = cp_w(1026u);
            ylo_1 = min(_e2424, ((C_4.y + _e2427) - 6.0));
            float _e2432 = yhi_1;
            float _e2435 = cp_w(1027u);
            yhi_1 = max(_e2432, ((C_4.y + _e2435) + 45.0));
        }
        float _e2442 = col_t;
        t1_3 = min(min(scene_len_3, _e2442), 1600.0);
        if ((abs(rd_10.y) > 1e-5)) {
            float _e2451 = ylo_1;
            float ya_3 = (_e2451 / rd_10.y);
            float _e2454 = yhi_1;
            float yb_2 = (_e2454 / rd_10.y);
            float _e2457 = t0_4;
            t0_4 = max(_e2457, min(ya_3, yb_2));
            float _e2460 = t1_3;
            t1_3 = min(_e2460, max(ya_3, yb_2));
        } else {
            float _e2463 = ylo_1;
            if (!((_e2463 > 0.0))) {
                float _e2469 = yhi_1;
                local_97 = (_e2469 < 0.0);
            } else {
                local_97 = true;
            }
            bool _e2473 = local_97;
            if (_e2473) {
                t1_3 = -1.0;
            }
        }
        float _e2485 = ign((in_1.position.xy + vec2(0.0, (fract((_e6 * 5.0)) * 53.0))));
        vec3 dcol_1 = ((vec3(0.62, 0.55, 0.34) * sunc) * 0.75);
        bool loop_init_24 = true;
        while(true) {
            if (!loop_init_24) {
                int _e2615 = j_5;
                j_5 = (_e2615 + 1);
            }
            loop_init_24 = false;
            int _e2495 = j_5;
            if ((_e2495 < 3)) {
            } else {
                break;
            }
            {
                int _e2498 = latest_1;
                int _e2499 = j_5;
                int _e2501 = j_5;
                int b_29 = ((_e2501 == 2) ? lastb_1 : (_e2498 - _e2499));
                if (!((b_29 < 0))) {
                    int _e2510 = j_5;
                    if ((_e2510 < 2)) {
                        local_99 = (b_29 == lastb_1);
                    } else {
                        local_99 = false;
                    }
                    bool _e2517 = local_99;
                    local_98 = _e2517;
                } else {
                    local_98 = true;
                }
                bool _e2519 = local_98;
                if (!(_e2519)) {
                    int _e2523 = j_5;
                    if ((_e2523 == 2)) {
                        int _e2528 = latest_1;
                        local_101 = (_e2528 != lastb_1);
                    } else {
                        local_101 = false;
                    }
                    bool _e2531 = local_101;
                    local_100 = _e2531;
                } else {
                    local_100 = true;
                }
                bool _e2533 = local_100;
                if (_e2533) {
                    continue;
                }
                vec4 _e2534 = cp_bomb(b_29);
                float a_30 = (_e6 - _e2534.w);
                bool big_4 = (b_29 == lastb_1);
                if (!((a_30 <= 0.0))) {
                    local_102 = (a_30 > (big_4 ? 32.0 : 1.2));
                } else {
                    local_102 = true;
                }
                bool _e2548 = local_102;
                if (_e2548) {
                    continue;
                }
                float _e2549 = cp_size(b_29);
                float amp_4 = (big_4 ? 1.0 : (0.55 * (1.0 - smoothstep(0.55, 1.15, a_30))));
                float _e2572 = t0_4;
                float _e2573 = t1_3;
                vec4 _e2574 = cp_front_march(rd_10, C_4, (C_4 + _e2534.xyz), a_30, amp_4, (big_4 ? 1.0 : (0.55 * _e2549)), (big_4 ? 1.0 : 3.0), (big_4 ? 32.0 : (12.0 * _e2549)), _e2572, _e2573, _e2485, dcol_1, amb_1);
                if ((_e2574.w < 0.999)) {
                    float kf_1 = (_e11 * fade);
                    float _e2579 = veil;
                    veil = (_e2579 * ((1.0 - kf_1) + (kf_1 * _e2574.w)));
                    if ((stage == 0u)) {
                        vec3 _e2588 = col;
                        vec3 _e2589 = col;
                        col = mix(_e2588, ((_e2589 * _e2574.w) + _e2574.xyz), kf_1);
                    } else {
                        vec4 _e2595 = hc;
                        float _e2607 = hc.w;
                        hc = vec4(((_e2595.xyz * ((1.0 - kf_1) + (kf_1 * _e2574.w))) + (_e2574.xyz * kf_1)), (_e2607 * ((1.0 - kf_1) + (kf_1 * _e2574.w))));
                    }
                }
            }
        }
    }
    if ((stage == 1u)) {
        vec4 _e2620 = hc;
        float _e2623 = col_t;
        return CpOut(_e2620, vec4(min(scene_len_3, 60000.0), min(_e2623, 60000.0), 0.0, 0.0));
    }
    float _e2630 = col_t;
    float lim_1 = min(scene_len_3, _e2630);
    if (have) {
        int _e2634 = latest_1;
        local_103 = (_e2634 >= 0);
    } else {
        local_103 = false;
    }
    bool _e2638 = local_103;
    if (_e2638) {
        float _e2649 = ign((in_1.position.xy + vec2((fract((_e6 * 3.0)) * 71.0), 13.0)));
        bool loop_init_25 = true;
        while(true) {
            if (!loop_init_25) {
                int _e3083 = b_15;
                b_15 = (_e3083 + 1);
            }
            loop_init_25 = false;
            int _e2655 = b_15;
            int _e2656 = latest_1;
            if ((_e2655 <= _e2656)) {
            } else {
                break;
            }
            {
                int _e2658 = b_15;
                vec4 _e2659 = cp_bomb(_e2658);
                float a_31 = (_e6 - _e2659.w);
                int _e2662 = b_15;
                bool big_5 = (_e2662 == lastb_1);
                float _e2664 = cp_burn(a_31, big_5);
                int _e2665 = b_15;
                float _e2666 = cp_size(_e2665);
                vec3 Cb = (C_4 + _e2659.xyz);
                vec3 mc = (Cb + vec3(0.0, 4.0, 0.0));
                float tm = max(dot(mc, rd_10), 0.0);
                float reach = (((big_5 ? 80.0 : 45.0) * _e2666) + 8.0);
                if (!((length((mc - (rd_10 * tm))) > (reach + 6.0)))) {
                    local_104 = ((tm - reach) > lim_1);
                } else {
                    local_104 = true;
                }
                bool _e2695 = local_104;
                if (_e2695) {
                    continue;
                }
                if ((_e2664 > 0.0)) {
                    float fr_1 = ((big_5 ? 23.0 : 13.75) * _e2666);
                    vec3 _e2702 = glow;
                    int _e2716 = b_15;
                    vec3 _e2720 = cp_flames(rd_10, Cb, fr_1, (big_5 ? (10.0 + (4.0 * _e2666)) : (6.0 + (4.0 * _e2666))), ((big_5 ? 10.6 : 8.0) * _e2666), lim_1, _e2649, _e6, (float(_e2716) * 7.3), _e2664);
                    glow = (_e2702 + _e2720);
                    f_9 = 0u;
                    bool loop_init_26 = true;
                    while(true) {
                        if (!loop_init_26) {
                            uint _e2802 = f_9;
                            f_9 = (_e2802 + 1u);
                        }
                        loop_init_26 = false;
                        uint _e2724 = f_9;
                        if ((_e2724 < 4u)) {
                        } else {
                            break;
                        }
                        {
                            int _e2727 = b_15;
                            uint _e2731 = f_9;
                            uint hk = ((uint(_e2727) * 8u) + _e2731);
                            float _e2735 = mh(hk, seed_17, 1793u);
                            float ang_7 = (TAU * _e2735);
                            float _e2742 = mh(hk, seed_17, 1794u);
                            float rr_4 = (((big_5 ? 71.0 : 35.0) * _e2666) * (0.4 + (0.65 * _e2742)));
                            vec2 off_5 = (vec2(cos(ang_7), sin(ang_7)) * rr_4);
                            vec2 gq = (_e2659.xz + off_5);
                            float _e2755 = cp_land(gq);
                            vec3 sc_2 = (C_4 + vec3(gq.x, _e2755, gq.y));
                            float _e2764 = mh(hk, seed_17, 1795u);
                            float start = (((rr_4 / CP_V) + 0.4) + (1.2 * _e2764));
                            float _e2769 = mh(hk, seed_17, 1796u);
                            float life_1 = (6.0 + (10.0 * _e2769));
                            float Is = (smoothstep(start, (start + 0.8), a_31) * (1.0 - smoothstep((life_1 * 0.5), life_1, a_31)));
                            vec3 _e2783 = glow;
                            float _e2785 = mh(hk, seed_17, 1797u);
                            float _e2791 = mh(hk, seed_17, 1798u);
                            vec3 _e2800 = cp_flames(rd_10, sc_2, (1.6 + (1.6 * _e2785)), (2.5 + (4.0 * _e2791)), 0.0, lim_1, _e2649, _e6, (float(hk) * 3.7), Is);
                            glow = (_e2783 + _e2800);
                        }
                    }
                    e_2 = 0u;
                    bool loop_init_27 = true;
                    while(true) {
                        if (!loop_init_27) {
                            uint _e2942 = e_2;
                            e_2 = (_e2942 + 1u);
                        }
                        loop_init_27 = false;
                        uint _e2807 = e_2;
                        if ((_e2807 < 14u)) {
                        } else {
                            break;
                        }
                        {
                            int _e2810 = b_15;
                            uint _e2814 = e_2;
                            uint hk_1 = ((uint(_e2810) * 32u) + _e2814);
                            float _e2817 = mh(hk_1, seed_17, 1809u);
                            float per = (2.4 + (1.8 * _e2817));
                            float _e2823 = mh(hk_1, seed_17, 1810u);
                            float ea = (fract(((a_31 + (per * _e2823)) / per)) * per);
                            float _e2831 = mh(hk_1, seed_17, 1811u);
                            float ang_8 = (TAU * _e2831);
                            float _e2838 = mh(hk_1, seed_17, 1812u);
                            float r0_3 = (((big_5 ? 19.0 : 11.0) * _e2666) * sqrt(_e2838));
                            float _e2843 = mh(hk_1, seed_17, 1813u);
                            float ph_2 = (TAU * _e2843);
                            float _e2848 = mh(hk_1, seed_17, 1814u);
                            vec3 _e2864 = cp_wind();
                            vec3 pe = (((Cb + vec3((cos(ang_8) * r0_3), ((0.5 + (ea * (2.5 + (3.0 * _e2848)))) + ((0.6 * ea) * ea)), (sin(ang_8) * r0_3))) + (_e2864 * (0.8 * ea))) + ((vec3(sin(((ea * 2.1) + ph_2)), 0.0, cos(((ea * 1.7) + ph_2))) * 1.4) * ea));
                            float te = dot(pe, rd_10);
                            if (!((te < 1.0))) {
                                local_105 = (te > lim_1);
                            } else {
                                local_105 = true;
                            }
                            bool _e2891 = local_105;
                            if (_e2891) {
                                continue;
                            }
                            float we = max(0.1, ((te * px_a) * 0.7));
                            float oe = length((pe - (rd_10 * te)));
                            if ((oe > (we * 3.0))) {
                                continue;
                            }
                            float fl_1 = (0.6 + (0.4 * sin(((_e6 * 23.0) + (ph_2 * 5.0)))));
                            vec3 _e2913 = glow;
                            glow = (_e2913 + (((((((vec3(3.6, 1.5, 0.35) * exp(-(pow((oe / we), 2.0)))) * min((0.1 / we), 1.0)) * (1.0 - (ea / per))) * (1.0 - (ea / per))) * fl_1) * _e2664) * 2.0));
                        }
                    }
                }
                if ((a_31 > 0.0)) {
                    local_106 = (a_31 < 0.8);
                } else {
                    local_106 = false;
                }
                bool _e2952 = local_106;
                if (_e2952) {
                    e_3 = 0u;
                    bool loop_init_28 = true;
                    while(true) {
                        if (!loop_init_28) {
                            uint _e3080 = e_3;
                            e_3 = (_e3080 + 1u);
                        }
                        loop_init_28 = false;
                        uint _e2955 = e_3;
                        if ((_e2955 < 20u)) {
                        } else {
                            break;
                        }
                        {
                            int _e2958 = b_15;
                            uint _e2962 = e_3;
                            uint hk_2 = ((uint(_e2958) * 64u) + _e2962);
                            float _e2966 = mh(hk_2, seed_17, 1825u);
                            float ang_9 = (TAU * _e2966);
                            float _e2969 = mh(hk_2, seed_17, 1826u);
                            float el = (0.25 + (1.1 * _e2969));
                            float _e2975 = mh(hk_2, seed_17, 1827u);
                            float sp = ((50.0 + (70.0 * _e2975)) * sqrt(_e2666));
                            vec3 v_6 = (vec3((cos(ang_9) * cos(el)), sin(el), (sin(ang_9) * cos(el))) * sp);
                            vec3 pa_2 = (((Cb + vec3(0.0, 1.5, 0.0)) + ((v_6 * (1.0 - exp((-(2.2) * a_31)))) / vec3(2.2))) - vec3(0.0, ((9.0 * a_31) * a_31), 0.0));
                            float a1_1 = max((a_31 - 0.03), 0.0);
                            vec3 pb_2 = (((Cb + vec3(0.0, 1.5, 0.0)) + ((v_6 * (1.0 - exp((-(2.2) * a1_1)))) / vec3(2.2))) - vec3(0.0, ((9.0 * a1_1) * a1_1), 0.0));
                            vec3 _e3038 = ray_seg(rd_10, pa_2, pb_2);
                            if ((_e3038.y > lim_1)) {
                                continue;
                            }
                            float ws = max(0.12, ((_e3038.y * px_a) * 0.6));
                            float _e3048 = mh(hk_2, seed_17, 1828u);
                            float lifeu = (1.0 - (a_31 / (0.4 + (0.4 * _e3048))));
                            vec3 _e3056 = glow;
                            glow = (_e3056 + (((((vec3(4.0, 2.8, 1.2) * exp(-(pow((_e3038.x / ws), 2.0)))) * min((0.12 / ws), 1.0)) * clamp(lifeu, 0.0, 1.0)) * clamp(lifeu, 0.0, 1.0)) * 2.5));
                        }
                    }
                }
            }
        }
        vec3 _e3086 = col;
        vec3 _e3087 = glow;
        float _e3090 = veil;
        col = (_e3086 + (((_e3087 * _e11) * fade) * (0.2 + (0.8 * _e3090))));
    }
    if (have) {
        float _e3100 = _group_0_binding_4_fs.resolution.y;
        float _e3104 = _group_0_binding_4_fs.view_params.w;
        float fpx_1 = (_e3100 / (2.0 * tan((_e3104 * 0.5))));
        bool loop_init_29 = true;
        while(true) {
            if (!loop_init_29) {
                int _e3218 = b_16;
                b_16 = (_e3218 + 1);
            }
            loop_init_29 = false;
            int _e3117 = b_16;
            if ((_e3117 < _e88)) {
            } else {
                break;
            }
            {
                int _e3119 = b_16;
                vec4 _e3120 = cp_bomb(_e3119);
                int _e3121 = b_16;
                float _e3122 = cp_release(_e3121);
                float since_1 = (_e6 - _e3122);
                if (!((since_1 <= 0.0))) {
                    local_107 = (_e6 >= _e3120.w);
                } else {
                    local_107 = true;
                }
                bool _e3132 = local_107;
                if (_e3132) {
                    continue;
                }
                int _e3133 = b_16;
                float _e3134 = cp_size(_e3133);
                int _e3135 = b_16;
                vec3 _e3136 = cp_fall(_e3135, _e6);
                vec3 pa_3 = (C_4 + _e3136);
                int _e3138 = b_16;
                vec3 _e3141 = cp_fall(_e3138, (_e6 - 0.035));
                vec3 pb_3 = (C_4 + _e3141);
                vec3 _e3143 = ray_seg(rd_10, pa_3, pb_3);
                if ((_e3143.y > (lim_1 + 2.0))) {
                    continue;
                }
                float show = smoothstep(0.0, 0.15, since_1);
                float w_16 = max((0.55 * _e3134), ((_e3143.y * px_a) * 0.7));
                float _e3158 = cov;
                cov = max(_e3158, ((exp(-(pow((_e3143.x / w_16), 2.0))) * min(((0.55 * _e3134) / w_16), 1.0)) * show));
                int _e3173 = b_16;
                int _e3176 = b_16;
                float _e3177 = cp_release(_e3176);
                vec3 _e3179 = cp_fall(_e3173, max((_e6 - 0.5), _e3177));
                vec3 qa = (C_4 + _e3179);
                vec3 _e3181 = ray_seg(rd_10, pb_3, qa);
                if ((_e3181.y < lim_1)) {
                    float wv = max((0.5 + (1.2 * _e3181.z)), ((_e3181.y * px_a) * 0.7));
                    float _e3194 = vap;
                    vap = max(_e3194, ((((exp(-(pow((_e3181.x / wv), 2.0))) * min(((0.5 + (1.2 * _e3181.z)) / wv), 1.0)) * (1.0 - _e3181.z)) * 0.22) * show));
                }
            }
        }
        vec3 bc_1 = (vec3(0.035, 0.034, 0.036) * ((amb_1 * 1.2) + (sunc * 0.25)));
        vec3 _e3231 = col;
        float _e3242 = vap;
        col = mix(_e3231, (vec3(0.85, 0.86, 0.88) * ((sunc * 0.6) + (amb_1 * 0.8))), (_e3242 * _e11));
        vec3 _e3245 = col;
        float _e3246 = cov;
        col = mix(_e3245, bc_1, (_e3246 * _e11));
    }
    if (have) {
        int _e3251 = latest_1;
        local_108 = (_e3251 >= 0);
    } else {
        local_108 = false;
    }
    bool _e3255 = local_108;
    if (_e3255) {
        int _e3256 = latest_1;
        b_17 = max((_e3256 - 3), 0);
        bool loop_init_30 = true;
        while(true) {
            if (!loop_init_30) {
                int _e3427 = b_17;
                b_17 = (_e3427 + 1);
            }
            loop_init_30 = false;
            int _e3262 = b_17;
            int _e3263 = latest_1;
            if ((_e3262 <= _e3263)) {
            } else {
                break;
            }
            {
                int _e3265 = b_17;
                vec4 _e3266 = cp_bomb(_e3265);
                float a_32 = (_e6 - _e3266.w);
                int _e3269 = b_17;
                bool big_6 = (_e3269 == lastb_1);
                if (!((a_32 <= 0.02))) {
                    local_109 = (a_32 > (big_6 ? 2.6 : 1.6));
                } else {
                    local_109 = true;
                }
                bool _e3281 = local_109;
                if (_e3281) {
                    continue;
                }
                int _e3282 = b_17;
                float _e3283 = cp_size(_e3282);
                float s_15 = (_e3283 * (big_6 ? 2.0 : 1.0));
                float rf_2 = (CP_V * a_32);
                vec2 c2_ = (C_4 + _e3266.xyz).xz;
                float a2_2 = max(dot(rd_10.xz, rd_10.xz), 1e-8);
                float bb_2 = -(dot(rd_10.xz, c2_));
                float disc_1 = ((bb_2 * bb_2) - (a2_2 * (dot(c2_, c2_) - (rf_2 * rf_2))));
                if ((disc_1 <= 0.0)) {
                    continue;
                }
                float sq_1 = sqrt(disc_1);
                e_4 = 0;
                bool loop_init_31 = true;
                while(true) {
                    if (!loop_init_31) {
                        int _e3424 = e_4;
                        e_4 = (_e3424 + 1);
                    }
                    loop_init_31 = false;
                    int _e3312 = e_4;
                    if ((_e3312 < 2)) {
                    } else {
                        break;
                    }
                    {
                        int _e3317 = e_4;
                        float t_11 = ((-(bb_2) + ((_e3317 == 1) ? sq_1 : -(sq_1))) / a2_2);
                        if (!((t_11 < 1.0))) {
                            local_110 = (t_11 > lim_1);
                        } else {
                            local_110 = true;
                        }
                        bool _e3330 = local_110;
                        if (_e3330) {
                            continue;
                        }
                        vec3 p_33 = (rd_10 * t_11);
                        vec3 q_24 = (p_33 - C_4);
                        float _e3335 = cp_land(q_24.xz);
                        float hg = (q_24.y - _e3335);
                        float hr = (s_15 * (2.0 + (0.012 * rf_2)));
                        if (!((hg < -1.5))) {
                            local_111 = (hg > (hr * 1.6));
                        } else {
                            local_111 = true;
                        }
                        bool _e3351 = local_111;
                        if (_e3351) {
                            continue;
                        }
                        vec2 radial = normalize((p_33.xz - c2_));
                        float gl = max(abs(dot(normalize(rd_10.xz), radial)), 0.22);
                        float ang_10 = atan(radial.y, radial.x);
                        int _e3374 = b_17;
                        float _e3378 = gnoise3_(vec3(((cos(ang_10) * rf_2) / 9.0), ((sin(ang_10) * rf_2) / 9.0), ((a_32 * 3.0) + float(_e3374))));
                        float al_6 = (((((((0.3 * s_15) * exp((-(a_32) / 0.5))) * exp((-(rf_2) / (260.0 * s_15)))) * smoothstep((hr * 1.6), (hr * 0.2), hg)) * smoothstep(-1.5, 0.0, hg)) * clamp(((_e3378 * 1.6) - 0.2), 0.0, 1.0)) / gl);
                        vec3 rc_2 = (vec3(0.62, 0.56, 0.45) * ((sunc * 0.75) + (amb_1 * 0.7)));
                        vec3 _e3419 = col;
                        col = mix(_e3419, rc_2, ((clamp(al_6, 0.0, 1.0) * _e11) * fade));
                    }
                }
            }
        }
    }
    if (have) {
        int _e3432 = latest_1;
        local_112 = (_e3432 >= 0);
    } else {
        local_112 = false;
    }
    bool _e3436 = local_112;
    if (_e3436) {
        float _e3440 = _group_0_binding_4_fs.resolution.y;
        float _e3444 = _group_0_binding_4_fs.view_params.w;
        float fpx_2 = (_e3440 / (2.0 * tan((_e3444 * 0.5))));
        vec2 pxy = in_1.position.xy;
        float wpx = (1.0 / fpx_2);
        int _e3461 = latest_1;
        b_18 = max((_e3461 - 6), 0);
        bool loop_init_32 = true;
        while(true) {
            if (!loop_init_32) {
                int _e3827 = b_18;
                b_18 = (_e3827 + 1);
            }
            loop_init_32 = false;
            int _e3467 = b_18;
            int _e3468 = latest_1;
            if ((_e3467 <= _e3468)) {
            } else {
                break;
            }
            {
                int _e3470 = b_18;
                vec4 _e3471 = cp_bomb(_e3470);
                float a_33 = (_e6 - _e3471.w);
                if (!((a_33 <= 0.0))) {
                    local_113 = (a_33 > 9.0);
                } else {
                    local_113 = true;
                }
                bool _e3482 = local_113;
                if (_e3482) {
                    continue;
                }
                vec3 Cb_1 = (C_4 + _e3471.xyz);
                vec3 mc_1 = (Cb_1 + vec3(0.0, 35.0, 0.0));
                float tm_1 = max(dot(mc_1, rd_10), 0.0);
                int _e3493 = b_18;
                int _e3498 = b_18;
                float _e3499 = cp_size(_e3498);
                float rch = (((_e3493 == lastb_1) ? 260.0 : 150.0) * _e3499);
                if (!((length((mc_1 - (rd_10 * tm_1))) > rch))) {
                    local_114 = ((tm_1 - rch) > lim_1);
                } else {
                    local_114 = true;
                }
                bool _e3511 = local_114;
                if (_e3511) {
                    continue;
                }
                float _e3514 = cp_w(1026u);
                float low_2 = ((C_4.y + min(_e3514, _e3471.y)) - 3.0);
                int _e3522 = b_18;
                int cnt = ((_e3522 == lastb_1) ? 72 : CP_DPB);
                i_19 = 0;
                bool loop_init_33 = true;
                while(true) {
                    if (!loop_init_33) {
                        int _e3824 = i_19;
                        i_19 = (_e3824 + 1);
                    }
                    loop_init_33 = false;
                    int _e3527 = i_19;
                    if ((_e3527 < cnt)) {
                    } else {
                        break;
                    }
                    {
                        int _e3529 = b_18;
                        int _e3532 = i_19;
                        CpChunk _e3534 = cp_chunk(((_e3529 * CP_DPB) + _e3532), a_33, Cb_1);
                        ch = _e3534;
                        float _e3537 = ch.live;
                        if (!((_e3537 <= 0.0))) {
                            float _e3545 = ch.p.y;
                            local_115 = (_e3545 < low_2);
                        } else {
                            local_115 = true;
                        }
                        bool _e3548 = local_115;
                        if (_e3548) {
                            continue;
                        }
                        vec3 _e3550 = ch.p;
                        float dist_1 = length(_e3550);
                        if (!((dist_1 > lim_1))) {
                            local_116 = (dist_1 < 1.0);
                        } else {
                            local_116 = true;
                        }
                        bool _e3559 = local_116;
                        if (_e3559) {
                            continue;
                        }
                        int _e3560 = b_18;
                        int _e3563 = i_19;
                        float _e3567 = mh(uint(((_e3560 * CP_DPB) + _e3563)), seed_17, 2464u);
                        int _e3568 = b_18;
                        if ((_e3567 < ((_e3568 == lastb_1) ? 0.6 : 0.33))) {
                            int _e3576 = b_18;
                            local_117 = (a_33 < ((_e3576 == lastb_1) ? 8.0 : 5.0));
                        } else {
                            local_117 = false;
                        }
                        bool burning = local_117;
                        vec3 _e3585 = ch.p;
                        vec3 _e3587 = ch.p;
                        float off_6 = length((_e3585 - (rd_10 * dot(_e3587, rd_10))));
                        float _e3593 = ch.s;
                        vec3 _e3597 = ch.v;
                        if ((off_6 > ((((_e3593 * 4.0) + (length(_e3597) * (burning ? 0.5 : 0.05))) + 1.5) + ((6.0 * dist_1) * wpx)))) {
                            continue;
                        }
                        vec3 _e3612 = ch.p;
                        vec3 gq_1 = (_e3612 - C_4);
                        float _e3616 = cp_land(gq_1.xz);
                        float _e3620 = cp_land(gq_1.xz);
                        ch.live = smoothstep((_e3616 - 1.0), (_e3620 + 1.5), gq_1.y);
                        float _e3626 = ch.live;
                        if ((_e3626 <= 0.0)) {
                            continue;
                        }
                        vec3 _e3630 = ch.p;
                        vec3 _e3631 = project_rel(_e3630);
                        if ((_e3631.z < 0.0)) {
                            continue;
                        }
                        vec4 _e3638 = _group_0_binding_4_fs.resolution;
                        vec2 q0_ = (_e3631.xy * _e3638.xy);
                        float _e3642 = ch.s;
                        float rad_2 = max(((_e3642 * fpx_2) / dist_1), 0.55);
                        vec3 _e3648 = ch.p;
                        vec3 _e3650 = ch.v;
                        vec3 _e3654 = project_rel((_e3648 - (_e3650 * 0.03)));
                        vec4 _e3658 = _group_0_binding_4_fs.resolution;
                        vec2 q1_3 = (_e3654.xy * _e3658.xy);
                        vec2 ab_5 = (q1_3 - q0_);
                        if (burning) {
                            vec3 _e3663 = ch.p;
                            vec3 _e3665 = ch.v;
                            vec3 _e3674 = project_rel(((_e3663 - (_e3665 * 0.45)) + vec3(0.0, 0.8, 0.0)));
                            vec4 _e3678 = _group_0_binding_4_fs.resolution;
                            vec2 q2_2 = (_e3674.xy * _e3678.xy);
                            vec2 tb_2 = (q2_2 - q0_);
                            float uu = clamp((dot((pxy - q0_), tb_2) / max(dot(tb_2, tb_2), 0.0001)), 0.0, 1.0);
                            float wd_1 = ((rad_2 * (0.7 + (2.2 * uu))) + 0.6);
                            float et = length((pxy - (q0_ + (tb_2 * uu))));
                            float _e3700 = smk;
                            float _e3711 = ch.live;
                            int _e3717 = b_18;
                            smk = max(_e3700, (((((clamp((1.0 - (et / wd_1)), 0.0, 1.0) * (1.0 - uu)) * 0.5) * _e3711) * step(0.5, _e3674.z)) * clamp((1.0 - (a_33 / ((_e3717 == lastb_1) ? 8.0 : 5.0))), 0.0, 1.0)));
                        }
                        if ((length((pxy - q0_)) > (((rad_2 * 1.5) + length(ab_5)) + 2.0))) {
                            continue;
                        }
                        float w_17 = clamp((dot((pxy - q0_), ab_5) / max(dot(ab_5, ab_5), 0.0001)), 0.0, 1.0);
                        float e_14 = length((pxy - (q0_ + (ab_5 * w_17))));
                        int _e3750 = b_18;
                        int _e3753 = i_19;
                        float _e3760 = cp_w(((CP_DB + (CP_DW * uint(((_e3750 * CP_DPB) + _e3753)))) + 8u));
                        float spin = (a_33 * _e3760);
                        float th_2 = atan((pxy.y - q0_.y), (pxy.x - q0_.x));
                        int _e3771 = i_19;
                        float lump = ((1.0 + (0.28 * sin((((th_2 * 3.0) + float(_e3771)) + spin)))) + (0.12 * sin(((th_2 * 5.0) - (spin * 1.3)))));
                        float _e3795 = ch.live;
                        float cv = ((clamp((((rad_2 * lump) + 0.5) - e_14), 0.0, 1.0) * _e3795) * clamp((rad_2 / max((length(ab_5) * 0.5), rad_2)), 0.0, 1.0));
                        float _e3804 = cov_1;
                        cov_1 = max(_e3804, cv);
                        if (burning) {
                            float _e3806 = hot_1;
                            int _e3814 = i_19;
                            hot_1 = max(_e3806, ((cv * exp((-(a_33) / 2.5))) * (0.75 + (0.25 * sin(((_e6 * 31.0) + float(_e3814)))))));
                        }
                    }
                }
            }
        }
        vec3 dirt = (vec3(0.035, 0.03, 0.026) * ((amb_1 * 1.5) + (sunc * 0.3)));
        vec3 smoke = (vec3(0.2, 0.19, 0.19) * ((amb_1 * 0.8) + (sunc * 0.3)));
        vec3 _e3850 = col;
        float _e3851 = smk;
        col = mix(_e3850, smoke, ((_e3851 * _e11) * fade));
        vec3 _e3855 = col;
        float _e3856 = cov_1;
        col = mix(_e3855, dirt, ((_e3856 * _e11) * fade));
        vec3 _e3860 = col;
        float _e3865 = hot_1;
        col = (_e3860 + (((vec3(3.2, 1.2, 0.22) * _e3865) * _e11) * fade));
    }
    if (have) {
        int _e3872 = latest_1;
        local_118 = (_e3872 == lastb_1);
    } else {
        local_118 = false;
    }
    bool _e3875 = local_118;
    if (_e3875) {
        vec4 _e3876 = cp_bomb(lastb_1);
        float a_34 = (_e6 - _e3876.w);
        float _e3879 = cp_size(lastb_1);
        vec3 Cf_2 = (C_4 + _e3876.xyz);
        float rc_3 = length(Cf_2.xz);
        float _e3899 = cp_cap;
        float Rd_1 = min((_e3879 * ((52.0 * (1.0 - exp((-(a_34) / 1.0)))) + (1.0 * min(a_34, 15.0)))), (_e3899 * 1.35));
        float _e3907 = cp_land(-(C_4.xz));
        float hc0_ = (-(Cf_2.y) - _e3907);
        float tfr = (a_34 - (rc_3 / CP_V));
        float E = (((max(((smoothstep(-0.08, 0.05, tfr) * ((0.6 * exp((-(tfr) / 0.8))) + (0.4 * exp((-(tfr) / 3.5))))) * smoothstep(2600.0, 900.0, rc_3)), ((0.6 * smoothstep((rc_3 - 30.0), (rc_3 + 4.0), Rd_1)) * (1.0 - smoothstep(9.0, 20.0, a_34)))) * smoothstep(40.0, 8.0, hc0_)) * fade) * _e11);
        if ((E > 0.002)) {
            vec3 dust_c = (vec3(0.5, 0.46, 0.4) * ((sunc * 0.55) + (amb_1 * 0.8)));
            vec3 _e3965 = col;
            float lum = dot(_e3965, vec3(0.2126, 0.7152, 0.0722));
            vec3 _e3971 = col;
            col = mix(_e3971, mix(vec3(lum), dust_c, 0.5), (0.26 * E));
            vec3 _e3978 = col;
            col = (_e3978 * mix(vec3(1.0), vec3(1.03, 0.99, 0.93), E));
            vec2 pxy_1 = in_1.position.xy;
            vec4 _e3991 = _group_0_binding_4_fs.resolution;
            vec2 res = _e3991.xy;
            float _e4000 = gnoise3_(vec3((pxy_1 / vec2((0.15 * res.y))), 3.1));
            float _e4010 = gnoise3_(vec3((pxy_1 / vec2((0.07 * res.y))), 7.7));
            float film = ((_e4000 * 0.8) + (_e4010 * 0.2));
            vec3 _e4014 = col;
            col = mix(_e4014, dust_c, ((0.12 * E) * smoothstep(0.35, 0.95, film)));
        }
        float tau_3 = (a_34 - (rc_3 / CP_V));
        float vis_4 = (((smoothstep(40.0, 8.0, hc0_) * smoothstep(2600.0, 900.0, rc_3)) * smoothstep(40.0, 90.0, rc_3)) * _e11);
        if ((vis_4 > 0.0)) {
            local_119 = (tau_3 > 0.2);
        } else {
            local_119 = false;
        }
        bool _e4044 = local_119;
        if (_e4044) {
            vec2 pxy_2 = in_1.position.xy;
            vec4 _e4049 = _group_0_binding_4_fs.resolution;
            vec2 res_1 = _e4049.xy;
            bool loop_init_34 = true;
            while(true) {
                if (!loop_init_34) {
                    uint _e4301 = i_20;
                    i_20 = (_e4301 + 1u);
                }
                loop_init_34 = false;
                uint _e4057 = i_20;
                if ((_e4057 < 12u)) {
                } else {
                    break;
                }
                {
                    uint _e4060 = i_20;
                    float _e4062 = mh(_e4060, seed_17, 976u);
                    float t0_6 = (0.25 + (1.4 * _e4062));
                    float age_1 = (tau_3 - t0_6);
                    if ((age_1 <= 0.0)) {
                        continue;
                    }
                    uint _e4070 = i_20;
                    float _e4072 = mh(_e4070, seed_17, 977u);
                    uint _e4077 = i_20;
                    float _e4079 = mh(_e4077, seed_17, 978u);
                    vec2 c_28 = (vec2((0.03 + (0.94 * _e4072)), (0.02 + (0.4 * pow(_e4079, 1.3)))) * res_1);
                    uint _e4088 = i_20;
                    float _e4090 = mh(_e4088, seed_17, 979u);
                    float r_17 = ((0.011 + (0.026 * pow(_e4090, 0.8))) * res_1.y);
                    vec2 d0_2 = (pxy_2 - c_28);
                    if ((dot(d0_2, d0_2) > ((16.0 * r_17) * r_17))) {
                        continue;
                    }
                    uint _e4108 = i_20;
                    float _e4110 = mh(_e4108, seed_17, 980u);
                    float life_2 = (smoothstep(0.0, 0.08, age_1) * (1.0 - smoothstep(6.0, 16.0, (age_1 + (4.0 * _e4110)))));
                    jj = 0u;
                    bool loop_init_35 = true;
                    while(true) {
                        if (!loop_init_35) {
                            uint _e4298 = jj;
                            jj = (_e4298 + 1u);
                        }
                        loop_init_35 = false;
                        uint _e4122 = jj;
                        if ((_e4122 < 4u)) {
                        } else {
                            break;
                        }
                        {
                            uint _e4125 = i_20;
                            uint _e4128 = jj;
                            float _e4131 = mh(((_e4125 * 7u) + _e4128), seed_17, 992u);
                            uint _e4132 = jj;
                            if ((_e4132 > 0u)) {
                                local_120 = (_e4131 > 0.3);
                            } else {
                                local_120 = false;
                            }
                            bool _e4140 = local_120;
                            if (_e4140) {
                                continue;
                            }
                            uint _e4141 = i_20;
                            uint _e4144 = jj;
                            uint k2_1 = ((_e4141 * 7u) + _e4144);
                            float _e4147 = mh(k2_1, seed_17, 993u);
                            uint _e4153 = jj;
                            float rj = ((_e4153 == 0u) ? r_17 : (r_17 * (0.22 + (0.3 * _e4147))));
                            float _e4159 = mh(k2_1, seed_17, 994u);
                            float ang_11 = (TAU * _e4159);
                            float _e4166 = mh(k2_1, seed_17, 995u);
                            uint _e4173 = jj;
                            vec2 cj = ((_e4173 == 0u) ? c_28 : (c_28 + ((vec2(cos(ang_11), sin(ang_11)) * r_17) * (1.4 + (0.9 * _e4166)))));
                            vec2 dj = (pxy_2 - cj);
                            float _e4180 = mh(k2_1, seed_17, 996u);
                            float rot_1 = (TAU * _e4180);
                            float cr_2 = cos(rot_1);
                            float sr = sin(rot_1);
                            float _e4195 = mh(k2_1, seed_17, 997u);
                            float stretch_1 = (1.0 + ((mix(0.4, 0.06, smoothstep(0.012, 0.03, (rj / res_1.y))) * 2.0) * _e4195));
                            vec2 e_15 = vec2((((dj.x * cr_2) + (dj.y * sr)) / stretch_1), ((-(dj.x) * sr) + (dj.y * cr_2)));
                            float th_3 = atan(e_15.y, e_15.x);
                            float _e4217 = mh(k2_1, seed_17, 998u);
                            float ph_3 = (TAU * _e4217);
                            float q_25 = ((length(e_15) / rj) * ((1.0 + (0.05 * sin(((3.0 * th_3) + ph_3)))) + (0.035 * sin(((5.0 * th_3) - (2.0 * ph_3))))));
                            if ((q_25 >= 1.4)) {
                                continue;
                            }
                            float body = (1.0 - smoothstep(0.3, 1.38, q_25));
                            float ring_1 = (body * mix(0.9, 1.15, smoothstep(0.1, 0.8, q_25)));
                            float _e4261 = gnoise3_(vec3((e_15 / vec2((0.8 * rj))), float((k2_1 % 97u))));
                            float mott = (0.94 + (0.12 * _e4261));
                            float _e4267 = mh(k2_1, seed_17, 999u);
                            uint _e4274 = jj;
                            float op = ((0.14 + (0.34 * pow(_e4267, 0.7))) * ((_e4274 == 0u) ? 1.0 : 0.85));
                            float _e4281 = keep;
                            keep = (_e4281 * (1.0 - (((ring_1 * mott) * op) * life_2)));
                            float _e4288 = shine;
                            shine = (_e4288 + (((body * smoothstep(0.3, -0.9, (dj.y / rj))) * op) * life_2));
                        }
                    }
                }
            }
            vec3 _e4304 = col;
            float _e4305 = keep;
            float _e4322 = shine;
            col = ((_e4304 * mix(1.0, _e4305, (vis_4 * fade))) + (((((vec3(0.42, 0.38, 0.33) * ((sunc * 0.45) + (amb_1 * 0.9))) * 0.4) * min(_e4322, 1.0)) * vis_4) * fade));
        }
    }
    vec3 _e4329 = col;
    vec3 _e4333 = linear_to_srgb(max(_e4329, vec3(0.0)));
    float _e4334 = capture();
    if ((_e4334 > 2.5)) {
        vec2 sp_1 = floor(in_1.position.xy);
        float chk = fract(((sp_1.x + sp_1.y) * 0.5));
        float ycc_y = ((_e4333.y * 0.5) + ((_e4333.x + _e4333.z) * 0.25));
        float ycc_co = (_e4333.x - _e4333.z);
        float ycc_cg = (_e4333.y - ((_e4333.x + _e4333.z) * 0.5));
        return CpOut(vec4(ycc_y, ((((chk < 0.25) ? ycc_co : ycc_cg) * 0.5) + 0.5), 0.0, 1.0), vec4(0.0));
    }
    return CpOut(vec4(_e4333, 1.0), vec4(0.0));
}

void main() {
    StageIn in_ = StageIn(gl_FragCoord, _vs2fs_location0);
    CpOut _e5 = carpetbomb(in_, 0u, vec4(0.0), 1000000000.0);
    _fs2p_location0 = _e5.c;
    return;
}

