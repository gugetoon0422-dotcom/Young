"""Blender 파일의 동작(액션)을 게임이 읽는 관절 값으로 뽑는다.

    /opt/bpyenv/bin/python tools/blender/export_anims.py [<.blend>] [<출력 .json>]
    기본: tools/blender/karin.blend → game/rigs/karin_blender.json
그다음 tools/blender/import_anims.gd 가 이 값을 game/rigs/karin_anims.tres 의 동작으로 넣는다.

- 액션마다 시작~끝 프레임을 한 프레임씩 읽는다(손·발 조절점 결과까지 반영한 최종 자세).
- 이름이 '_' 로 시작하는 액션은 건너뛴다(연습용).
- 되풀이 동작(LOOP 이름)은 마지막 프레임이 첫 프레임과 같으면 마지막을 뺀다(이음새가 두 번 나오지 않게).
- 회전: 게임 뼈의 부모 기준 회전(라디안, 시계 방향 +). 골반은 위치도(게임 도트).
"""
import json
import math
import os
import sys

import bpy

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
S = 0.01
LOOP = {'idle', 'run', 'jump', 'fall'}


def angle(m):
    """뼈의 방향(Y 축)을 게임 화면 기준 각도로 (x 오른쪽, y 아래, 시계 방향 +)."""
    v = m.col[1]
    return math.atan2(-v[2], v[0])


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('-')]
    src = os.path.abspath(args[0]) if len(args) > 0 else os.path.join(ROOT, 'tools', 'blender', 'karin.blend')
    out = os.path.abspath(args[1]) if len(args) > 1 else os.path.join(ROOT, 'game', 'rigs', 'karin_blender.json')
    bpy.ops.wm.open_mainfile(filepath=src)
    sc = bpy.context.scene
    arm = next(o for o in sc.objects if o.type == 'ARMATURE')
    spec = json.load(open(os.path.join(ROOT, 'game', 'art', 'karin', '1080', 'parts.json'), encoding='utf-8'))
    game_bones = spec['bones']
    root = next(b for b, v in game_bones.items() if v[0] == '')
    rest_root = arm.pose.bones[root].bone.head_local
    if arm.animation_data is None:
        arm.animation_data_create()
    result = {'fps': sc.render.fps, 'anims': {}}
    for act in bpy.data.actions:
        if act.name.startswith('_'):
            continue
        arm.animation_data.action = act
        if hasattr(arm.animation_data, 'action_slot') and len(getattr(act, 'slots', [])):
            arm.animation_data.action_slot = act.slots[0]
        f0, f1 = (int(round(x)) for x in act.frame_range)
        frames = []
        for f in range(f0, f1 + 1):
            sc.frame_set(f)
            pb = arm.pose.bones
            d = {b: angle(pb[b].matrix) - angle(pb[b].bone.matrix_local) for b in game_bones}
            rot = {b: d[b] - (d[v[0]] if v[0] else 0.0) for b, v in game_bones.items()}
            h = pb[root].head - rest_root
            frames.append({'rot': {b: round(r, 5) for b, r in rot.items()},
                           'move': [round(h[0] / S, 2), round(-h[2] / S, 2)]})
        loop = act.name in LOOP or act.get('loop', False)
        if loop and len(frames) > 1 and same(frames[0], frames[-1]):
            frames.pop()
        result['anims'][act.name] = {'loop': bool(loop), 'frames': frames}
        print(f'  {act.name}: {len(frames)}프레임 ({len(frames) / sc.render.fps:.2f}초){" 반복" if loop else ""}')
    json.dump(result, open(out, 'w', encoding='utf-8'), ensure_ascii=False)
    print('저장:', out)


def same(a, b):
    return all(abs(a['rot'][k] - b['rot'][k]) < 1e-4 for k in a['rot']) and \
        all(abs(x - y) < 0.01 for x, y in zip(a['move'], b['move']))


if __name__ == '__main__':
    main()
