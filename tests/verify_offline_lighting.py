"""Focused CPU snapshot + real Cycles bounce renders; no tool installation."""
from pathlib import Path
import argparse
import json
import os
import shutil
import subprocess
import time
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from run import command


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--render', action='store_true')
    parser.add_argument('--app', action='store_true', help='Actual app CPU capture, movies and cold portable reopen')
    parser.add_argument('--gui', action='store_true', help='Routed controls and native-raster regression on the existing private Windows desktop')
    args = parser.parse_args()
    folder = ROOT / 'output' / ('offline-cpu-' + str(time.time_ns()))
    folder.mkdir(parents=True)
    env = os.environ.copy()
    env['PYTHONDONTWRITEBYTECODE'] = '1'
    for key in ['APPDATA', 'LOCALAPPDATA', 'USERPROFILE', 'BLENDER_USER_CONFIG']:
        env[key] = str(folder / key)
        Path(env[key]).mkdir()
    print(folder, flush=True)
    launch = command('tests/offline_lighting_smoke.gd', headless=True,
                     extra=['--', str(folder)])
    result = subprocess.run(launch, env=env, capture_output=True, text=True, timeout=60)
    log = result.stdout + result.stderr
    (folder / 'snapshot.log').write_text(log, encoding='utf-8')
    print(log, flush=True)
    assert result.returncode == 0 and 'SCRIPT ERROR' not in log and 'FAIL ' not in log
    report = json.loads((folder / 'snapshot-result.json').read_bytes())
    assert report['failures'] == 0
    if args.gui:
        assert os.name == 'nt', 'Graphical checks require the existing private Windows desktop launcher'
        launch = command('tests/offline_lighting_gui.gd', headless=False,
                         extra=['--log-file', str(folder / 'gui-engine.log'), '--', str(folder)])
        result = subprocess.run(launch, env=env, capture_output=True, text=True, timeout=240)
        log = result.stdout + result.stderr
        (folder / 'gui-launcher.log').write_text(log, encoding='utf-8')
        print(log, flush=True)
        assert result.returncode == 0 and not any(s in log for s in ['SCRIPT ERROR', 'ERROR:', 'FAIL ', 'ObjectDB instances leaked'])
        report['gui'] = json.loads((folder / 'gui-result.json').read_bytes())
        assert report['gui']['failures'] == 0
        receipt = json.loads(Path(launch[launch.index('--receipt') + 1]).read_bytes())
        assert receipt['exit'] == 0 and receipt['job_closed'] and receipt['desktop_closed'] and receipt['child_desktop_confirmed'] and not receipt['foreground_child_observed']
        report['private_desktop'] = receipt
    if args.app:
        report['app'] = []
        for phase in ['writer', 'reader']:
            launch = command('tests/offline_lighting_app.gd', headless=True,
                             extra=['--', str(folder), *(['--read'] if phase == 'reader' else [])])
            result = subprocess.run(launch, env=env, capture_output=True, text=True, timeout=360)
            log = result.stdout + result.stderr
            (folder / ('app-' + phase + '.log')).write_text(log, encoding='utf-8')
            print(log, flush=True)
            assert result.returncode == 0 and not any(s in log for s in ['SCRIPT ERROR', 'ERROR:', 'FAIL ', 'ObjectDB instances leaked'])
            receipt = json.loads((folder / (phase + '-result.json')).read_bytes())
            assert receipt['failures'] == 0
            report['app'].append(receipt)
        report['videos'] = {}
        probe = Path(env.get('HYBRID_FFMPEG', 'C:/Program Files/ffmpeg/bin/ffmpeg.exe')).with_name('ffprobe.exe')
        for theme in ['neon', 'light']:
            movie = report['app'][0]['measurements'][theme + '_movie']
            data = json.loads(subprocess.check_output([str(probe), '-v', 'error', '-count_frames', '-show_streams', '-of', 'json', movie], text=True))
            video = next(s for s in data['streams'] if s['codec_type'] == 'video')
            assert (video['codec_name'], video['width'], video['height'], video['r_frame_rate'], video['nb_read_frames']) == ('h264', 960, 540, '24/1', '2')
            report['videos'][theme] = {k: video[k] for k in ['codec_name', 'width', 'height', 'r_frame_rate', 'nb_read_frames']}
    if args.render:
        blender = env.get('HYBRID_BLENDER', 'C:/Program Files/Blender Foundation/Blender 5.1/blender.exe')
        recipe = json.loads((folder / 'frame.json').read_bytes())
        report['renders'] = {}
        for bounces in [0, 1, 4]:
            target = folder / ('bounces-' + str(bounces))
            target.mkdir()
            shutil.copyfile(folder / 'scene.glb', target / 'scene.glb')
            recipe['settings']['bounces'] = bounces
            (target / 'frame.json').write_text(json.dumps(recipe), encoding='utf-8')
            started = time.monotonic()
            result = subprocess.run([blender, '--background', '--factory-startup', '--disable-autoexec',
                                     '--python-exit-code', '1', '--python', str(ROOT / 'tools/offline_cycles.py'),
                                     '--', str(target)], env=env, capture_output=True, text=True, timeout=180,
                                    creationflags=subprocess.CREATE_NO_WINDOW if os.name == 'nt' else 0)
            (target / 'render.log').write_text(result.stdout + result.stderr, encoding='utf-8')
            assert result.returncode == 0, result.stdout + result.stderr
            receipt = json.loads((target / 'result.json').read_bytes())
            assert receipt['engine'] == 'CYCLES' and receipt['device'] == 'CPU' and receipt['max_bounces'] == bounces
            assert (target / 'traced.png').is_file()
            receipt['seconds'] = time.monotonic() - started
            report['renders'][str(bounces)] = receipt
            print('PASS real CPU Cycles render:', bounces, 'bounces', receipt['seconds'], 's', flush=True)
        for kind in ['sun', 'spot']:
            target = folder / kind
            target.mkdir()
            shutil.copyfile(folder / 'scene.glb', target / 'scene.glb')
            recipe['lights'][0]['type'] = kind
            recipe['lights'][0]['angle'] = 35
            (target / 'frame.json').write_text(json.dumps(recipe), encoding='utf-8')
            result = subprocess.run([blender, '--background', '--factory-startup', '--disable-autoexec',
                                     '--python-exit-code', '1', '--python', str(ROOT / 'tools/offline_cycles.py'),
                                     '--', str(target)], env=env, capture_output=True, text=True, timeout=180,
                                    creationflags=subprocess.CREATE_NO_WINDOW if os.name == 'nt' else 0)
            (target / 'render.log').write_text(result.stdout + result.stderr, encoding='utf-8')
            assert result.returncode == 0, result.stdout + result.stderr
            report['renders'][kind] = json.loads((target / 'result.json').read_bytes())
            print('PASS real CPU light type:', kind, flush=True)
        result = subprocess.run(command('tests/offline_bounce_pixels.gd', headless=True,
                                       extra=['--', str(folder)]), env=env,
                                capture_output=True, text=True, timeout=30)
        print(result.stdout + result.stderr, flush=True)
        assert result.returncode == 0 and 'SCRIPT ERROR' not in result.stdout + result.stderr
        report['pixels'] = json.loads((folder / 'bounce-pixels.json').read_bytes())
    (folder / 'verification.json').write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')


if __name__ == '__main__':
    main()
