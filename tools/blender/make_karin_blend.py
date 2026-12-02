"""카린 동작용 Blender 파일을 만든다 (Blender 5.3).

    /opt/bpyenv/bin/python tools/blender/make_karin_blend.py [--force] [--sample]

출력: tools/blender/karin.blend  (이미 있으면 --force 없이는 덮어쓰지 않는다 — 디렉터가 잡은 동작을 지키기 위해)
  - 뼈대 karin_rig: 게임 뼈대(game/art/karin/1080/parts.json)와 같은 이름·관절 자리. 화면(앞에서 본 면) 안에서만 돈다.
  - 부위 그림: 뼈에 붙은 판. 클릭해도 뼈만 골라지도록 선택을 막아 두었다.
  - 손·발 조절점(ik_*): 끌면 팔꿈치·무릎이 따라온다. 무릎·팔꿈치가 굽는 방향은 pole_* 이 정한다.
  - 참고 그림(달리기 통짜 그림 5장): '참고' 모음, 처음엔 숨김.
  - 1 도트 = 0.01 (Blender 단위). 초당 60 프레임(게임과 같음).
--sample --out <파일>: 확인용 동작 test_pose 를 넣은 파일을 따로 만든다(코드 자세 idle → g1w → g1h → jump, 손·발 조절점은 끔).
게임으로 가져오기: tools/blender/export_anims.py → tools/blender/import_anims.gd (docs/RIG_GUIDE.md)
"""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
KEY = 'karin'
ART = os.path.join(ROOT, 'game', 'art', KEY, '1080')
OUT = os.path.join(ROOT, 'tools', 'blender', KEY + '.blend')
S = 0.01          # 1 도트
FPS = 60
DEPTH = 0.002     # 그리는 순서 한 칸의 앞뒤 간격

# 손·발 조절점: [아래 마디 뼈, 조절점 이름, 조절점 부모, 굽는 방향 점 이름, 굽는 방향(도트, 관절 기준)]
IK = [['lfl', 'ik_foot_f', '', 'pole_knee_f', (40, 0)],
      ['lbl', 'ik_foot_b', '', 'pole_knee_b', (40, 0)],
      ['afl', 'ik_hand_f', 'torso', 'pole_elbow_f', (-40, 0)],
      ['abl', 'ik_hand_b', 'torso', 'pole_elbow_b', (-40, 0)]]


def g2b(x, y, depth=0.0):
    """게임 도트 좌표(x 오른쪽, y 아래) → Blender (x 오른쪽, z 위, 카메라는 -y 쪽에서 본다)."""
    return Vector((x * S, -depth, -y * S))


def main():
    force, sample = '--force' in sys.argv, '--sample' in sys.argv
    out = sys.argv[sys.argv.index('--out') + 1] if '--out' in sys.argv else OUT
    if os.path.exists(out) and not force:
        print('이미 있음(덮어쓰지 않음). 정말 다시 만들려면 --force:', out)
        return
    d = json.load(open(os.path.join(ART, 'parts.json'), encoding='utf-8'))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.fps = FPS
    sc.frame_start, sc.frame_end = 0, 59
    sc.view_settings.view_transform = 'Standard'

    # ── 뼈대 ──
    bones, tips = d['bones'], d['bone_tips']
    pos = {}
    def gpos(b):
        if b not in pos:
            par, p = bones[b][0], bones[b][1]
            base = gpos(par) if par else (0.0, 0.0)
            pos[b] = (base[0] + p[0], base[1] + p[1])
        return pos[b]
    for b in bones:
        gpos(b)
    arm_data = bpy.data.armatures.new(KEY + '_rig')
    arm_data.display_type = 'OCTAHEDRAL'
    arm = bpy.data.objects.new(KEY + '_rig', arm_data)
    arm.show_in_front = True
    sc.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    eb = arm_data.edit_bones
    order = []
    while len(order) < len(bones):
        for b in bones:
            if b not in order and (bones[b][0] == '' or bones[b][0] in order):
                order.append(b)
    for b in order:
        e = eb.new(b)
        hx, hy = pos[b]
        t = tips.get(b, [0, 24])
        if math.hypot(*t) < 4:
            t = [0, 4]
        e.head = g2b(hx, hy)
        e.tail = g2b(hx + t[0], hy + t[1])
        e.align_roll(Vector((0, -1, 0)))     # 뼈의 Z 축이 카메라 쪽 → Z 회전 = 화면 안의 회전
        if bones[b][0]:
            e.parent = eb[bones[b][0]]
        e.use_deform = False
    for low, tgt, tpar, pole, pdir in IK:
        lb = eb[low]
        e = eb.new(tgt)
        e.head = lb.tail.copy()
        e.tail = lb.tail + Vector((0, 0, -0.12))
        e.align_roll(Vector((0, -1, 0)))
        e.use_deform = False
        if tpar:
            e.parent = eb[tpar]
        knee = lb.head
        e = eb.new(pole)
        e.head = knee + Vector((pdir[0] * S, 0, -pdir[1] * S))
        e.tail = e.head + Vector((0, 0, 0.06))
        e.align_roll(Vector((0, -1, 0)))
        e.use_deform = False
        e.parent = eb[tpar or 'pelvis']
    bpy.ops.object.mode_set(mode='POSE')
    for pb in arm.pose.bones:
        pb.rotation_mode = 'XYZ'
        pb.lock_rotation = (True, True, False)       # 화면 안에서만 돈다
        pb.lock_scale = (True, True, True)           # 크기는 바꾸지 않는다(도트가 뭉개진다)
        movable = pb.name == 'pelvis' or pb.name.startswith(('ik_', 'pole_'))
        pb.lock_location = (not movable, not movable, True)   # 골반과 조절점만 옮길 수 있다(뼈의 Z = 앞뒤 방향은 막음)
        pb.lock_ik_x = pb.lock_ik_y = True
    # 손·발 조절점: 굽는 방향 각도는 기본 자세가 그대로 유지되는 값을 고른다
    for low, tgt, tpar, pole, pdir in IK:
        pb = arm.pose.bones[low]
        c = pb.constraints.new('IK')
        c.name = 'IK'
        c.target, c.subtarget = arm, tgt
        c.pole_target, c.pole_subtarget = arm, pole
        c.chain_count = 2
        best = keep = None
        up, tb, pl = arm.pose.bones[bones[low][0]], arm.pose.bones[tgt], arm.pose.bones[pole]
        rest_t = tb.matrix.copy()
        for ang in range(-180, 180, 90):
            c.pole_angle = math.radians(ang)
            tb.matrix = rest_t
            bpy.context.view_layer.update()
            err = sum((arm.pose.bones[n].matrix.col[1].xyz - arm.pose.bones[n].bone.matrix_local.col[1].xyz).length
                      for n in (low, up.name))
            # 굽힘 시험: 조절점을 관절 뿌리 쪽으로 30% 당겼을 때 무릎·팔꿈치가 pole 쪽으로 나가야 한다
            root = up.head.copy()
            tb.matrix = Matrix.Translation(root + (rest_t.translation - root) * 0.7) @ rest_t.to_3x3().to_4x4()
            bpy.context.view_layer.update()
            line = rest_t.translation - root
            side = lambda v: line.x * (v - root).z - line.z * (v - root).x
            ok = side(arm.pose.bones[low].head) * side(pl.head) > 0
            if ok and err < 1e-3 and best is None:     # 기본 자세를 그대로 두면서(오차 0) 바른 쪽으로 굽는 각도
                best = (err, ang)
            if err < 1e-3 and keep is None:
                keep = (err, ang)
        tb.matrix = rest_t
        bpy.context.view_layer.update()
        if best is None:   # 알려진 문제: 거의 곧게 선 다리는 바른 쪽으로 굽는 각도를 못 찾는다 → 기본 자세만 지키는 각도로 둔다(굽는 방향은 아직 틀릴 수 있음)
            best = keep or (9.9, 0)
        c.pole_angle = math.radians(best[1])
        print(f'  {low}: 굽는 방향 각도 {best[1]}° (기본 자세 오차 {best[0]:.4f})')
    # 조절점은 색을 달리해 눈에 띄게
    arm_data.collections.new('몸')
    ctl = arm_data.collections.new('조절점')
    for b in arm_data.bones:
        if b.name.startswith(('ik_', 'pole_')):
            ctl.assign(b)
            arm.pose.bones[b.name].color.palette = 'THEME01' if b.name.startswith('ik_') else 'THEME03'
        else:
            arm_data.collections['몸'].assign(b)
    bpy.ops.object.mode_set(mode='OBJECT')
    bpy.context.view_layer.update()

    # ── 부위 그림 ──
    parts = d['parts']
    for i, (bone, part, k) in enumerate(d['draw_order']):
        p = parts[part]
        obj = plane(part, p, k, os.path.join(ART, part + '.png'))
        sc.collection.objects.link(obj)
        obj.parent, obj.parent_type, obj.parent_bone = arm, 'BONE', bone
        bpy.context.view_layer.update()
        obj.matrix_world = Matrix.Translation(g2b(*pos[bone], depth=i * DEPTH))
        obj.hide_select = True
    # ── 참고 그림 ──
    ref = bpy.data.collections.new('참고')
    sc.collection.children.link(ref)
    for n in range(5):
        name = f'frame_run_{n}'
        if name in parts:
            obj = plane(name, parts[name], 1.0, os.path.join(ART, name + '.png'), alpha=0.45)
            ref.objects.link(obj)
            obj.location = g2b(0, 0, depth=-0.05 - n * DEPTH)
            obj.hide_select = True
            obj.hide_viewport = obj.hide_render = n != 0
    bpy.context.view_layer.layer_collection.children['참고'].hide_viewport = True
    ref.hide_render = True

    # ── 카메라 (앞에서, 1 도트 = 1 화소로 렌더) ──
    cam = bpy.data.objects.new('camera', bpy.data.cameras.new('camera'))
    cam.data.type = 'ORTHO'
    sc.render.resolution_x, sc.render.resolution_y = 320, 320
    cam.data.ortho_scale = 320 * S
    cam.location = (0, -5, 1.2)
    cam.rotation_euler = (math.radians(90), 0, 0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.film_transparent = True
    sc.render.filter_size = 0.01

    if sample:
        sample_action(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode='POSE')
    setup_view()
    bpy.ops.wm.save_as_mainfile(filepath=out)
    bpy.ops.file.make_paths_relative()          # 그림은 저장소 안의 상대 경로로 (디렉터 컴퓨터에서도 찾도록)
    bpy.ops.wm.save_as_mainfile(filepath=out)
    print('저장:', out)


def plane(name, p, k, path, alpha=1.0):
    """도트 그림 한 장을 붙인 판. 원점 = 그림의 관절(pivot)."""
    w, h = p['size']
    px, py = p['pivot']
    me = bpy.data.meshes.new(name)
    vs = [g2b(-px, -py), g2b(w - px, -py), g2b(w - px, h - py), g2b(-px, h - py)]
    me.from_pydata([tuple(v) for v in vs], [], [(3, 2, 1, 0)])
    uv = me.uv_layers.new()
    for li, (u, v) in zip(range(4), [(0, 0), (1, 0), (1, 1), (0, 1)]):
        uv.data[li].uv = (u, v)
    # 면 순서 (3,2,1,0) = 아래왼, 아래오른, 위오른, 위왼
    me.materials.append(material(name, path, k, alpha))
    return bpy.data.objects.new(name, me)


def material(name, path, k, alpha):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.surface_render_method = 'DITHERED'
    nt = m.node_tree
    nt.nodes.clear()
    img = nt.nodes.new('ShaderNodeTexImage')
    img.image = bpy.data.images.load(path, check_existing=True)
    img.interpolation = 'Closest'              # 도트 그대로
    em = nt.nodes.new('ShaderNodeEmission')
    em.inputs['Strength'].default_value = k     # 먼 쪽 팔·다리는 어둡게(게임과 같은 값)
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    mix = nt.nodes.new('ShaderNodeMixShader')
    am = nt.nodes.new('ShaderNodeMath')
    am.operation, am.inputs[1].default_value = 'MULTIPLY', alpha
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    nt.links.new(img.outputs['Color'], em.inputs['Color'])
    nt.links.new(img.outputs['Alpha'], am.inputs[0])
    nt.links.new(am.outputs[0], mix.inputs[0])
    nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs['Surface'])
    return m


def setup_view():
    """파일을 열었을 때 앞에서 본 2D 화면, 그림이 보이는 표시 방식."""
    for scr in bpy.data.screens:
        for area in scr.areas:
            if area.type == 'VIEW_3D':
                sp = area.spaces[0]
                sp.shading.type = 'MATERIAL'
                r = sp.region_3d
                r.view_perspective = 'ORTHO'
                r.view_rotation = Matrix.Rotation(math.radians(90), 4, 'X').to_quaternion()
                r.view_location = (0, 0, 1.2)
                r.view_distance = 3.2


# 확인용 동작: 코드 자세(game/scripts/anims.gd)를 그대로 옮긴다. 'up' 뼈는 +, 'down' 뼈는 - 가 게임의 회전 방향
CODE_BASE = {"px": 0.0, "py": 0.0, "torso": 2.0, "head": 0.0, "afu": 14.0, "afl": 34.0, "wp": 14.0, "abu": -12.0, "abl": 20.0,
             "lfu": 12.0, "lfl": -8.0, "lbu": -14.0, "lbl": -6.0}
CODE_P = {"idle": {},
          "g1w": {"torso": -12.0, "head": 6.0, "afu": 200.0, "afl": 24.0, "wp": 26.0, "abu": 24.0, "abl": 36.0, "px": -6.0, "lfu": 4.0, "lbu": -6.0},
          "g1h": {"torso": 24.0, "head": -12.0, "afu": 42.0, "afl": 6.0, "wp": 12.0, "abu": -66.0, "abl": 16.0, "px": 18.0, "py": 9.0, "lfu": 46.0, "lfl": -30.0, "lbu": -38.0, "lbl": -6.0},
          "jump": {"torso": 6.0, "lfu": 58.0, "lfl": -84.0, "lbu": -6.0, "lbl": -40.0, "afu": 40.0, "afl": 30.0, "abu": -44.0, "abl": 26.0}}


def sample_action(arm):
    bones = json.load(open(os.path.join(ART, 'parts.json'), encoding='utf-8'))['bones']
    arm.animation_data_create()
    act = bpy.data.actions.new('test_pose')
    act.use_fake_user = True
    arm.animation_data.action = act
    for c in arm.pose.bones[0].id_data.pose.bones:
        for con in c.constraints:
            con.influence = 0.0                  # 확인용 동작은 각도로만 잡는다
    for f, name in enumerate(['idle', 'g1w', 'g1h', 'jump']):
        pose = dict(CODE_BASE, **CODE_P[name])
        for b, v in bones.items():
            pb = arm.pose.bones[b]
            if b == 'pelvis':
                pb.location = (pose['px'] * S, -pose['py'] * S, 0)   # 골반 뼈는 위를 향하므로 뼈 기준 X=오른쪽, Y=위
                pb.keyframe_insert('location', frame=f * 10)
            if v[2] in ('up', 'down') and b in pose:
                g = math.radians(pose[b]) * (1 if v[2] == 'up' else -1)   # 게임의 회전(시계 방향 +)
                pb.rotation_euler = (0, 0, -g)                            # Blender 는 반시계 방향 +
                pb.keyframe_insert('rotation_euler', frame=f * 10)
    for fc in act_fcurves(act):
        for kp in fc.keyframe_points:
            kp.interpolation = 'CONSTANT'


def act_fcurves(act):
    if hasattr(act, 'fcurves') and len(act.fcurves):
        return list(act.fcurves)
    out = []
    for layer in getattr(act, 'layers', []):
        for strip in layer.strips:
            for bag in strip.channelbags:
                out.extend(bag.fcurves)
    return out


if __name__ == '__main__':
    main()
