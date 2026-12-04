"""영상을 이음매 없이 반복되게 만든다 (끝 0.5초를 처음 장면으로 서서히 섞음)

    python3 tools/video_loop.py <원본.mp4> <결과.mp4> [--k 12] [--size 1920x1080]

결과 순서: 원본 K..N-K-1 그대로 → 마지막 K장은 원본 끝 장면과 처음 K장을 섞어(끝→처음) → 다시 K 로 이어진다.
그래서 반복할 때 튀지 않는다. 길이는 N-K 장. 소리는 넣지 않는다.
"""
import subprocess
import sys

import numpy as np


def frames(src, w, h):
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-i', src, '-vf', f'scale={w}:{h}:flags=lanczos', '-f', 'rawvideo',
                          '-pix_fmt', 'rgb24', '-'], stdout=subprocess.PIPE)
    n = w * h * 3
    while True:
        b = p.stdout.read(n)
        if len(b) < n:
            break
        yield np.frombuffer(b, np.uint8).reshape(h, w, 3)
    p.wait()


def main():
    a = sys.argv[1:]
    k = int(a[a.index('--k') + 1]) if '--k' in a else 12
    w, h = map(int, (a[a.index('--size') + 1] if '--size' in a else '1920x1080').split('x'))
    src, dst = a[0], a[1]
    fps = subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'v:0', '-show_entries', 'stream=r_frame_rate',
                          '-of', 'csv=p=0', src], capture_output=True, text=True).stdout.strip()
    n = sum(1 for _ in frames(src, 64, 36))
    head = []
    for i, f in enumerate(frames(src, w, h)):
        head.append(f.copy())
        if i + 1 == k:
            break
    out = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{w}x{h}', '-r', fps,
                            '-i', '-', '-an', '-c:v', 'libx264', '-crf', '16', '-pix_fmt', 'yuv420p', dst], stdin=subprocess.PIPE)
    for i, f in enumerate(frames(src, w, h)):
        if i < k:
            continue
        if i < n - k:
            out.stdin.write(f.tobytes())
        else:
            j = i - (n - k)
            t = (j + 1) / (k + 1)
            t = t * t * (3 - 2 * t)
            mix = f.astype(np.float32) * (1 - t) + head[j].astype(np.float32) * t
            out.stdin.write(np.clip(mix + 0.5, 0, 255).astype(np.uint8).tobytes())
    out.stdin.close()
    out.wait()
    print(dst, 'frames', n - k, 'fps', fps)


if __name__ == '__main__':
    main()
