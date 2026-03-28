#!/usr/bin/env python3
"""Inject squat, pushup, and pullup animations into the humanoid GLB."""

import json
import struct
import math
import copy
import sys
import os

def quat_mul(a, b):
    """Multiply two quaternions [x, y, z, w]."""
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return [
        aw*bx + ax*bw + ay*bz - az*by,
        aw*by - ax*bz + ay*bw + az*bx,
        aw*bz + ax*by - ay*bx + az*bw,
        aw*bw - ax*bx - ay*by - az*bz,
    ]

def quat_from_axis_angle(axis, angle_deg):
    """Create quaternion from axis and angle in degrees."""
    angle_rad = math.radians(angle_deg)
    s = math.sin(angle_rad / 2)
    c = math.cos(angle_rad / 2)
    return [axis[0]*s, axis[1]*s, axis[2]*s, c]

def lerp_quat(a, b, t):
    """Simple linear interpolation of quaternions (normalized)."""
    result = [a[i] + t * (b[i] - a[i]) for i in range(4)]
    length = math.sqrt(sum(x*x for x in result))
    return [x/length for x in result]

def lerp_vec3(a, b, t):
    return [a[i] + t * (b[i] - a[i]) for i in range(3)]

def read_glb(path):
    with open(path, 'rb') as f:
        magic = f.read(4)
        assert magic == b'glTF'
        version = struct.unpack('<I', f.read(4))[0]
        total_length = struct.unpack('<I', f.read(4))[0]

        # Read JSON chunk
        json_chunk_len = struct.unpack('<I', f.read(4))[0]
        json_chunk_type = f.read(4)
        assert json_chunk_type == b'JSON'
        json_data = json.loads(f.read(json_chunk_len))

        # Read BIN chunk
        bin_chunk_len = struct.unpack('<I', f.read(4))[0]
        bin_chunk_type = f.read(4)
        assert bin_chunk_type == b'BIN\x00'
        bin_data = bytearray(f.read(bin_chunk_len))

    return json_data, bin_data

def write_glb(path, json_data, bin_data):
    json_bytes = json.dumps(json_data, separators=(',', ':')).encode('utf-8')
    # Pad JSON to 4-byte alignment
    while len(json_bytes) % 4 != 0:
        json_bytes += b' '
    # Pad BIN to 4-byte alignment
    while len(bin_data) % 4 != 0:
        bin_data += b'\x00'

    total = 12 + 8 + len(json_bytes) + 8 + len(bin_data)

    with open(path, 'wb') as f:
        f.write(b'glTF')
        f.write(struct.pack('<I', 2))
        f.write(struct.pack('<I', total))
        # JSON chunk
        f.write(struct.pack('<I', len(json_bytes)))
        f.write(b'JSON')
        f.write(json_bytes)
        # BIN chunk
        f.write(struct.pack('<I', len(bin_data)))
        f.write(b'BIN\x00')
        f.write(bytes(bin_data))

def add_buffer_data(json_data, bin_data, data_bytes, target=None):
    """Append data to the binary buffer and create a bufferView + accessor."""
    # Align to 4 bytes
    while len(bin_data) % 4 != 0:
        bin_data += b'\x00'

    offset = len(bin_data)
    bin_data += data_bytes

    # Update buffer length
    json_data['buffers'][0]['byteLength'] = len(bin_data)

    bv_idx = len(json_data['bufferViews'])
    bv = {
        'buffer': 0,
        'byteOffset': offset,
        'byteLength': len(data_bytes),
    }
    if target is not None:
        bv['target'] = target
    json_data['bufferViews'].append(bv)

    return bv_idx, bin_data

def add_accessor(json_data, bv_idx, component_type, count, acc_type, min_val=None, max_val=None):
    acc_idx = len(json_data['accessors'])
    acc = {
        'bufferView': bv_idx,
        'componentType': component_type,
        'count': count,
        'type': acc_type,
    }
    if min_val is not None:
        acc['min'] = min_val
    if max_val is not None:
        acc['max'] = max_val
    json_data['accessors'].append(acc)
    return acc_idx

def pack_floats(values):
    return struct.pack(f'<{len(values)}f', *values)

def create_animation(json_data, bin_data, name, duration, keyframes):
    """
    Create a GLTF animation.

    keyframes: dict mapping node_index -> {
        'translation': [(time, [x,y,z]), ...],
        'rotation': [(time, [x,y,z,w]), ...],
    }
    """
    samplers = []
    channels = []

    for node_idx, tracks in keyframes.items():
        for path, frames in tracks.items():
            times = [f[0] for f in frames]
            values = [f[1] for f in frames]

            # Pack time data
            time_bytes = pack_floats(times)
            bv_idx, bin_data = add_buffer_data(json_data, bin_data, time_bytes)
            time_acc = add_accessor(json_data, bv_idx, 5126, len(times), 'SCALAR',
                                    [min(times)], [max(times)])

            # Pack value data
            if path == 'translation':
                flat = [v for vec in values for v in vec]
                val_bytes = pack_floats(flat)
                bv_idx, bin_data = add_buffer_data(json_data, bin_data, val_bytes)
                val_acc = add_accessor(json_data, bv_idx, 5126, len(values), 'VEC3')
            elif path == 'rotation':
                flat = [v for vec in values for v in vec]
                val_bytes = pack_floats(flat)
                bv_idx, bin_data = add_buffer_data(json_data, bin_data, val_bytes)
                val_acc = add_accessor(json_data, bv_idx, 5126, len(values), 'VEC4')

            sampler_idx = len(samplers)
            samplers.append({
                'input': time_acc,
                'output': val_acc,
                'interpolation': 'LINEAR',
            })
            channels.append({
                'sampler': sampler_idx,
                'target': {
                    'node': node_idx,
                    'path': path,
                },
            })

    anim = {
        'name': name,
        'samplers': samplers,
        'channels': channels,
    }

    if 'animations' not in json_data:
        json_data['animations'] = []
    json_data['animations'].append(anim)

    return bin_data

def get_node_rest(json_data, node_idx):
    """Get rest rotation and translation of a node."""
    node = json_data['nodes'][node_idx]
    rot = node.get('rotation', [0, 0, 0, 1])
    trans = node.get('translation', [0, 0, 0])
    return list(rot), list(trans)

def make_squat_keyframes(json_data):
    """Generate squat animation keyframes."""
    # Node indices
    HIPS = 66
    SPINE = 55
    L_UPLEG = 60
    R_UPLEG = 65
    L_LEG = 59
    R_LEG = 64

    hips_rot, hips_trans = get_node_rest(json_data, HIPS)
    spine_rot, _ = get_node_rest(json_data, SPINE)
    l_upleg_rot, _ = get_node_rest(json_data, L_UPLEG)
    r_upleg_rot, _ = get_node_rest(json_data, R_UPLEG)
    l_leg_rot, _ = get_node_rest(json_data, L_LEG)
    r_leg_rot, _ = get_node_rest(json_data, R_LEG)

    # Squat: hips go down, upper legs rotate forward, lower legs bend
    squat_depth = 0.35  # how far hips drop

    hips_squat_trans = [hips_trans[0], hips_trans[1] - squat_depth, hips_trans[2] - 0.05]

    # Rotate upper legs forward (around local X axis) ~70°
    hip_bend = quat_from_axis_angle([1, 0, 0], 70)
    l_upleg_squat = quat_mul(l_upleg_rot, hip_bend)
    r_upleg_squat = quat_mul(r_upleg_rot, hip_bend)

    # Rotate lower legs back (around local X axis) ~-70° to keep feet planted
    knee_bend = quat_from_axis_angle([1, 0, 0], -70)
    l_leg_squat = quat_mul(l_leg_rot, knee_bend)
    r_leg_squat = quat_mul(r_leg_rot, knee_bend)

    # Spine leans forward ~15°
    spine_lean = quat_from_axis_angle([1, 0, 0], 15)
    spine_squat = quat_mul(spine_rot, spine_lean)

    # 5 keyframes: stand -> squat -> stand -> squat -> stand (2 reps)
    times = [0.0, 1.0, 2.0, 3.0, 4.0]

    return {
        HIPS: {
            'translation': [
                (0.0, hips_trans), (1.0, hips_squat_trans),
                (2.0, hips_trans), (3.0, hips_squat_trans),
                (4.0, hips_trans),
            ],
            'rotation': [
                (0.0, hips_rot), (1.0, hips_rot),
                (2.0, hips_rot), (3.0, hips_rot),
                (4.0, hips_rot),
            ],
        },
        SPINE: {
            'rotation': [
                (0.0, spine_rot), (1.0, spine_squat),
                (2.0, spine_rot), (3.0, spine_squat),
                (4.0, spine_rot),
            ],
        },
        L_UPLEG: {
            'rotation': [
                (0.0, l_upleg_rot), (1.0, l_upleg_squat),
                (2.0, l_upleg_rot), (3.0, l_upleg_squat),
                (4.0, l_upleg_rot),
            ],
        },
        R_UPLEG: {
            'rotation': [
                (0.0, r_upleg_rot), (1.0, r_upleg_squat),
                (2.0, r_upleg_rot), (3.0, r_upleg_squat),
                (4.0, r_upleg_rot),
            ],
        },
        L_LEG: {
            'rotation': [
                (0.0, l_leg_rot), (1.0, l_leg_squat),
                (2.0, l_leg_rot), (3.0, l_leg_squat),
                (4.0, l_leg_rot),
            ],
        },
        R_LEG: {
            'rotation': [
                (0.0, r_leg_rot), (1.0, r_leg_squat),
                (2.0, r_leg_rot), (3.0, r_leg_squat),
                (4.0, r_leg_rot),
            ],
        },
    }, 4.0

def make_pushup_keyframes(json_data):
    """Generate pushup animation keyframes."""
    HIPS = 66
    SPINE = 55
    L_ARM = 27
    R_ARM = 51
    L_FOREARM = 26
    R_FOREARM = 50

    hips_rot, hips_trans = get_node_rest(json_data, HIPS)
    spine_rot, _ = get_node_rest(json_data, SPINE)
    l_arm_rot, _ = get_node_rest(json_data, L_ARM)
    r_arm_rot, _ = get_node_rest(json_data, R_ARM)
    l_forearm_rot, _ = get_node_rest(json_data, L_FOREARM)
    r_forearm_rot, _ = get_node_rest(json_data, R_FOREARM)

    # Pushup: body goes horizontal, arms bend
    # Rotate entire body forward 90° at hips
    body_forward = quat_from_axis_angle([1, 0, 0], 90)
    hips_pushup_rot = quat_mul(hips_rot, body_forward)
    hips_pushup_trans = [hips_trans[0], 0.45, hips_trans[2] + 0.3]

    # Arms extend to sides and down for pushup position
    arm_extend = quat_from_axis_angle([0, 0, 1], -60)
    l_arm_pushup = quat_mul(l_arm_rot, arm_extend)
    arm_extend_r = quat_from_axis_angle([0, 0, 1], 60)
    r_arm_pushup = quat_mul(r_arm_rot, arm_extend_r)

    # Forearms bend for down position
    elbow_bend = quat_from_axis_angle([1, 0, 0], 90)
    l_forearm_down = quat_mul(l_forearm_rot, elbow_bend)
    r_forearm_down = quat_mul(r_forearm_rot, elbow_bend)

    # Down position: hips lower
    hips_down_trans = [hips_pushup_trans[0], hips_pushup_trans[1] - 0.15, hips_pushup_trans[2]]

    # 5 keyframes: plank -> down -> up -> down -> up
    return {
        HIPS: {
            'translation': [
                (0.0, hips_pushup_trans), (1.0, hips_down_trans),
                (2.0, hips_pushup_trans), (3.0, hips_down_trans),
                (4.0, hips_pushup_trans),
            ],
            'rotation': [
                (0.0, hips_pushup_rot), (1.0, hips_pushup_rot),
                (2.0, hips_pushup_rot), (3.0, hips_pushup_rot),
                (4.0, hips_pushup_rot),
            ],
        },
        L_ARM: {
            'rotation': [
                (0.0, l_arm_pushup), (1.0, l_arm_pushup),
                (2.0, l_arm_pushup), (3.0, l_arm_pushup),
                (4.0, l_arm_pushup),
            ],
        },
        R_ARM: {
            'rotation': [
                (0.0, r_arm_pushup), (1.0, r_arm_pushup),
                (2.0, r_arm_pushup), (3.0, r_arm_pushup),
                (4.0, r_arm_pushup),
            ],
        },
        L_FOREARM: {
            'rotation': [
                (0.0, l_forearm_rot), (1.0, l_forearm_down),
                (2.0, l_forearm_rot), (3.0, l_forearm_down),
                (4.0, l_forearm_rot),
            ],
        },
        R_FOREARM: {
            'rotation': [
                (0.0, r_forearm_rot), (1.0, r_forearm_down),
                (2.0, r_forearm_rot), (3.0, r_forearm_down),
                (4.0, r_forearm_rot),
            ],
        },
    }, 4.0

def make_pullup_keyframes(json_data):
    """Generate pullup animation keyframes."""
    HIPS = 66
    L_ARM = 27
    R_ARM = 51
    L_FOREARM = 26
    R_FOREARM = 50

    hips_rot, hips_trans = get_node_rest(json_data, HIPS)
    l_arm_rot, _ = get_node_rest(json_data, L_ARM)
    r_arm_rot, _ = get_node_rest(json_data, R_ARM)
    l_forearm_rot, _ = get_node_rest(json_data, L_FOREARM)
    r_forearm_rot, _ = get_node_rest(json_data, R_FOREARM)

    # Pullup: arms up, body goes up and down
    # Raise arms up
    arm_up_l = quat_from_axis_angle([0, 0, 1], 90)
    l_arm_up = quat_mul(l_arm_rot, arm_up_l)
    arm_up_r = quat_from_axis_angle([0, 0, 1], -90)
    r_arm_up = quat_mul(r_arm_rot, arm_up_r)

    # Forearms bend when pulling up
    elbow_bend = quat_from_axis_angle([1, 0, 0], 90)
    l_forearm_bent = quat_mul(l_forearm_rot, elbow_bend)
    r_forearm_bent = quat_mul(r_forearm_rot, elbow_bend)

    # Hips hang low then pull up
    hips_hang = [hips_trans[0], hips_trans[1] - 0.15, hips_trans[2]]
    hips_up = [hips_trans[0], hips_trans[1] + 0.25, hips_trans[2]]

    # 5 keyframes: hang -> up -> hang -> up -> hang
    return {
        HIPS: {
            'translation': [
                (0.0, hips_hang), (1.0, hips_up),
                (2.0, hips_hang), (3.0, hips_up),
                (4.0, hips_hang),
            ],
        },
        L_ARM: {
            'rotation': [
                (0.0, l_arm_up), (1.0, l_arm_up),
                (2.0, l_arm_up), (3.0, l_arm_up),
                (4.0, l_arm_up),
            ],
        },
        R_ARM: {
            'rotation': [
                (0.0, r_arm_up), (1.0, r_arm_up),
                (2.0, r_arm_up), (3.0, r_arm_up),
                (4.0, r_arm_up),
            ],
        },
        L_FOREARM: {
            'rotation': [
                (0.0, l_forearm_rot), (1.0, l_forearm_bent),
                (2.0, l_forearm_rot), (3.0, l_forearm_bent),
                (4.0, l_forearm_rot),
            ],
        },
        R_FOREARM: {
            'rotation': [
                (0.0, r_forearm_rot), (1.0, r_forearm_bent),
                (2.0, r_forearm_rot), (3.0, r_forearm_bent),
                (4.0, r_forearm_rot),
            ],
        },
    }, 4.0


def main():
    glb_path = os.path.join(os.path.dirname(__file__), '..', 'assets', 'models', 'humanoid.glb')
    glb_path = os.path.normpath(glb_path)

    print(f'Reading {glb_path}...')
    json_data, bin_data = read_glb(glb_path)
    bin_data = bytearray(bin_data)

    print(f'Original: {len(json_data.get("animations", []))} animations')

    # Remove existing animations
    json_data['animations'] = []

    # Add squat animation
    print('Adding squat animation...')
    kf, dur = make_squat_keyframes(json_data)
    bin_data = create_animation(json_data, bin_data, 'Squat', dur, kf)

    # Add pushup animation
    print('Adding pushup animation...')
    kf, dur = make_pushup_keyframes(json_data)
    bin_data = create_animation(json_data, bin_data, 'Pushup', dur, kf)

    # Add pullup animation
    print('Adding pullup animation...')
    kf, dur = make_pullup_keyframes(json_data)
    bin_data = create_animation(json_data, bin_data, 'Pullup', dur, kf)

    print(f'Final: {len(json_data["animations"])} animations')
    for a in json_data['animations']:
        print(f'  - "{a["name"]}": {len(a["channels"])} channels, {len(a["samplers"])} samplers')

    print(f'Writing {glb_path}...')
    write_glb(glb_path, json_data, bin_data)
    print('Done!')

if __name__ == '__main__':
    main()
