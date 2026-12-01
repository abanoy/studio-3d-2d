"""Focused native scene/compute check, using the existing private GPU launcher."""
from pathlib import Path
import argparse
import json
import os
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from run import command


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--graphics', action='store_true')
    parser.add_argument('--app', action='store_true', help='Private native preview/movie and cold reopen checks')
    parser.add_argument('--cycles', action='store_true', help='Also render a small frame through the preserved Cycles CPU backend')
    args = parser.parse_args()
    folder = ROOT / 'output' / ('native-trace-' + str(time.time_ns()))
    folder.mkdir(parents=True)
    env = os.environ.copy()
    env['PYTHONDONTWRITEBYTECODE'] = '1'
    for key in ['APPDATA', 'LOCALAPPDATA', 'USERPROFILE']:
        env[key] = str(folder / key)
        Path(env[key]).mkdir()
    print(folder, flush=True)
    phases = [('writer', 'tests/native_trace_app.gd', []), ('reader', 'tests/native_trace_app.gd', ['--read'])] if args.app else [('smoke', 'tests/native_trace_smoke.gd', ['--graphics'] if args.graphics else [])]
    if args.cycles and not args.app:
        phases[0][2].append('--cycles')
    reports = []
    for phase, script, flags in phases:
        launch = command(script, headless=not (args.graphics or args.app),
                         extra=['--rendering-method', 'forward_plus', '--log-file', str(folder / (phase + '-engine.log')),
                                '--', str(folder), *flags])
        (folder / (phase + '-launch.json')).write_text(json.dumps(launch, indent=2), encoding='utf-8')
        process = subprocess.Popen(launch, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                   text=True, creationflags=subprocess.CREATE_NO_WINDOW if os.name == 'nt' else 0)
        print('PRIVATE_LAUNCHER_PID', process.pid, flush=True)
        log, _ = process.communicate(timeout=600)
        (folder / (phase + '-launcher.log')).write_text(log, encoding='utf-8')
        print(log, flush=True)
        print('EXIT', process.returncode, flush=True)
        report = {'phase': phase, 'exit': process.returncode, 'folder': str(folder)}
        if '--receipt' in launch:
            report['private_desktop'] = json.loads(Path(launch[launch.index('--receipt') + 1]).read_bytes())
        reports.append(report)
        (folder / 'verification.json').write_text(json.dumps(reports, indent=2), encoding='utf-8')
        if 'private_desktop' in report:
            receipt = report['private_desktop']
            assert receipt.get('job_closed') and receipt.get('desktop_closed') and not receipt.get('foreground_child_observed'), receipt
        assert process.returncode == 0 and not any(s in log for s in ['SCRIPT ERROR', 'ERROR:', 'FAIL ']), log
        result = json.loads((folder / (phase + '-result.json' if args.app else 'result.json')).read_bytes())
        assert result['failures'] == 0
        if args.app and phase == 'writer':
            probe = 'C:/Program Files/ffmpeg/bin/ffprobe.exe'
            for theme in ['neon', 'light']:
                movie = result['measurements'][theme + '_movie']
                media = json.loads(subprocess.check_output([probe, '-v', 'error', '-count_frames', '-show_streams', '-of', 'json', movie], text=True))
                video = next(s for s in media['streams'] if s['codec_type'] == 'video')
                assert (video['codec_name'], video['width'], video['height'], video['r_frame_rate'], video['nb_read_frames']) == ('h264', 960, 540, '24/1', '2')
                (folder / (theme + '-probe.json')).write_text(json.dumps(media, indent=2), encoding='utf-8')


if __name__ == '__main__':
    main()
