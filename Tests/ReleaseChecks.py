"""Exercise the offline release audit against good and deliberately broken logs.

Run python3 -B Tests/ReleaseChecks.py in the project. No Metal device needed.
The only writes are to a temporary directory. Gameplay never reads these files.
"""
import contextlib
import csv
import io
import re
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPORTS = ROOT/'Reports'/'release'
sys.path.insert(0, str(ROOT/'Tools'))
import CheckDrive
import CheckStops


class MissionLogs(unittest.TestCase):
    def log(self, key):
        if key in CheckStops.ORIGINAL:
            root = REPORTS/'missions'
        else:
            collection = 'audit' if key in CheckStops.STILL_FRAMES or key in CheckStops.REELS else 'missions'
            root = ROOT/'Reports'/'hard-shoulder'/collection
        return (root/(key + '.txt')).read_text()

    def test_every_activity(self):
        for key in CheckStops.CASES:
            with self.subTest(key=key):
                self.assertGreater(CheckStops.validate(key, self.log(key)), 0)

    def test_broken_or_incomplete(self):
        for key, (_, _, required) in CheckStops.CASES.items():
            text = self.log(key)
            wrong_view = (text.replace('Metal RT', 'Touring', 1) if key in CheckStops.REELS
                          else text.replace('1920x1080', '1280x720', 1))
            for label, replacement in [
                ('unfinished', text.split('PASS')[0]),
                ('event', text.replace(required[0], 'omitted')),
                ('view', wrong_view),
                ('aborted', text + '\nFAIL • interrupted\n')
            ]:
                with self.subTest(key=key, issue=label), self.assertRaises(ValueError):
                    CheckStops.validate(key, replacement)

    def test_real_capture_dimensions_and_completion(self):
        evidence = ROOT/'Evidence'
        frame = evidence/'Reflections'/'16-ferry-reflection-on.png'
        CheckStops.check_png(frame)
        with self.assertRaisesRegex(ValueError, '1920'):
            CheckStops.check_png(evidence/'first-street-rt.png')
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder)/frame.name
            path.write_bytes(frame.read_bytes()[:-1])
            with self.assertRaisesRegex(ValueError, 'incomplete PNG'):
                CheckStops.check_png(path)
            with self.assertRaisesRegex(ValueError, 'missing capture'):
                CheckStops.validate('gallery', self.log('gallery'), Path(folder))

    def test_overwritten_frame(self):
        text = self.log('gallery').replace('01-on-foot  ', '00-title  ')
        with self.assertRaisesRegex(ValueError, 'duplicate frame'):
            CheckStops.validate('gallery', text)

    def test_a_station_unlock_must_cycle(self):
        for key in ['studios', 'studios-touring']:
            with self.subTest(key=key), self.assertRaises(ValueError):
                CheckStops.validate(key, self.log(key).replace('station order and wrap checked', 'skipped'))

    def test_shadow_control_and_reflections(self):
        with self.assertRaises(ValueError):
            CheckStops.validate('headlamps', self.log('headlamps').replace('touring  1920', 'other  1920'))
        text = self.log('gallery')
        with self.assertRaises(ValueError):
            CheckStops.validate('gallery', re.sub(r' / \d+ RT tris', ' / 0 RT tris', text, count=1))
        with self.assertRaises(ValueError):
            CheckStops.validate('gallery', re.sub(r'\d+ pixels changed >8', '0 pixels changed >8', text))
        self.assertEqual(CheckStops.validate('gallery', text), 25)

    def test_coverage_of_new_stops(self):
        for key, frame, check in [
            ('calls', '02-nel', 'a pursuit keeps the same plate on reload'),
            ('lifts', 'theft-215', 'latched and seated'),
            ('workshop', 'hatch-rim3', 'cancel keeps paid work'),
            ('workshop-touring', 'classic-rear', 'manual save and reload')
        ]:
            text = self.log(key)
            incomplete = re.sub(r'^' + frame + r'  .*?$', '', text, flags=re.M)
            for broken in [incomplete, text.replace(check, 'omitted', 1)]:
                with self.subTest(key=key), self.assertRaises(ValueError):
                    CheckStops.validate(key, broken)

    def test_staged_frame_coverage(self):
        for key, frame in [('blues', '08-mirror'), ('double', 'Dispatch-insert-3'),
                           ('double', 'Midge-12-stock'), ('home', '08b-pentland'),
                           ('headland', '07-night'), ('panels', 'classic-quarter'), ('kite', '14-homeward')]:
            text = self.log(key)
            self.assertIn(frame + '  ', text)
            with self.subTest(key=key, frame=frame), self.assertRaisesRegex(ValueError, 'named captures'):
                CheckStops.validate(key, text.replace(frame + '  ', 'other  ', 1))

    def test_staged_pass_labels(self):
        for key, original, altered in [
            ('blues', 'PASS • ten matched views', 'Plan • ten matched views\nPASS • another scene'),
            ('double', '2 saves reloaded', '1 saves reloaded'),
            ('double', 'evaded after ', 'failed after '),
            ('home', 'PASS • the lamp returns', 'Failed • the lamp returns'),
            ('headland', 'PASS • nine matched headland views', 'PASS • nine matched headland views skipped'),
            ('panels', 'PASS • stop without second charge', 'Skipped • stop without second charge'),
            ('kite', 'PASS • fourteen locked views', 'PASS • fourteen locked views skipped'),
        ]:
            text = self.log(key)
            self.assertIn(original, text)
            with self.subTest(key=key, original=original), self.assertRaises(ValueError):
                CheckStops.validate(key, text.replace(original, altered, 1))

    def test_kite_requires_metal_rt_and_geometry(self):
        text = self.log('kite')
        self.assertEqual(CheckStops.validate('kite', text), 14)
        for pattern, replacement in [(r'Metal RT • controlled', 'Touring • controlled'),
                                     (r' / \d+ RT tris', ' / 0 RT tris'),
                                     (r' / \d+ BLAS', ' / 0 BLAS'),
                                     (r' / \d+ BLAS', '')]:
            with self.subTest(replacement=replacement), self.assertRaises(ValueError):
                CheckStops.validate('kite', re.sub(pattern, replacement, text, count=1))

    def test_reel_cut_and_frame_coverage(self):
        for key, original, altered in [
            ('double-reel', 'The carbon copy • 4', 'The carbon copy • 3'),
            ('double-reel', '2846 video frames', '2845 video frames'),
            ('double-reel', '4552800 stereo samples', '1 stereo samples'),
            ('home-reel', 'A9 • across the water', 'Northbound'),
            ('home-reel', '5110 frames', '5109 frames'),
        ]:
            text = self.log(key)
            self.assertIn(original, text)
            with self.subTest(key=key, original=original), self.assertRaises(ValueError):
                CheckStops.validate(key, text.replace(original, altered, 1))

    def test_reel_media_is_required_when_requested(self):
        with tempfile.TemporaryDirectory() as folder:
            for key in CheckStops.REELS:
                with self.subTest(key=key), self.assertRaisesRegex(ValueError, 'missing clip'):
                    CheckStops.validate(key, self.log(key), Path(folder))

    def test_other_route_is_not_a_substitute(self):
        for a, b in [('wicker', 'bus-cabin'), ('grid-west', 'grid-east'),
                     ('crane-m1', 'crane-west'), ('market', 'market-retry'),
                     ('old-a9', 'drumochter'), ('studios', 'studios-touring')]:
            for key, swapped in [(a, b), (b, a)]:
                with self.subTest(key=key), self.assertRaises(ValueError):
                    CheckStops.validate(key, self.log(swapped))

    def test_ferry_duplicates_and_missing_resume(self):
        text = self.log('ferries')
        for altered in [text.replace('scilly-b', 'scilly-a'),
                        text.replace('manual reload true', 'manual reload false', 1),
                        text.replace('island manual save, reload', 'no save', 1)]:
            with self.assertRaises(ValueError):
                CheckStops.validate('ferries', altered)

    def test_render_coverage(self):
        for key in ['inn','darts','wicker','market','market-retry','bus-cabin',
                    'pilot','soundings','crane-m1','crane-west','old-a9','drumochter']:
            text = re.sub(r'\b\d+ (draws|render steps|rendered steps|drawn ticks|timed steps)\b',
                          r'1 \1', self.log(key))
            with self.subTest(key=key), self.assertRaises(ValueError):
                CheckStops.validate(key, text)


class MainlandLogs(unittest.TestCase):
    def test_published_logs_omit_user_directories(self):
        reports = list((ROOT/'Reports').rglob('drive-*.txt'))
        self.assertGreaterEqual(len(reports), 4)
        for report in reports:
            for line in report.read_text().splitlines():
                if line.startswith('executable '):
                    name = line.removeprefix('executable ')
                    with self.subTest(report=report.relative_to(ROOT)):
                        self.assertFalse(Path(name).is_absolute(), 'use a bundle-relative name')
                        self.assertNotIn('..', Path(name).parts)

    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.path = Path(temp.name)
        for name in ['drive-save.txt', 'drive-resume.txt', 'trace-save.csv',
                     'trace-resume.csv', 'memory-save.csv', 'memory-resume.csv', 'slow.csv']:
            shutil.copyfile(REPORTS/'rt'/name, self.path/name)

    def audit(self):
        with contextlib.redirect_stdout(io.StringIO()):
            return CheckDrive.check(self.path)

    def change(self, filename, old, new):
        file = self.path/filename
        data = file.read_text()
        self.assertIn(old, data)
        file.write_text(data.replace(old, new, 1))

    def test_full_runs_agree(self):
        preset, rt = self.audit()
        with contextlib.redirect_stdout(io.StringIO()):
            other, touring = CheckDrive.check(REPORTS/'touring')
        self.assertEqual((preset, other), ('Metal RT', 'Touring'))
        self.assertEqual(rt, touring)
        for folder, expected in [('touring', 'Touring'), ('rt', 'Metal RT')]:
            with self.subTest(folder=folder), contextlib.redirect_stdout(io.StringIO()):
                mode, trace = CheckDrive.check(REPORTS/'archive'/folder)
                self.assertEqual(mode, expected)
                self.assertEqual(trace, rt)

    def test_missing_dunnet_signature(self):
        self.change('drive-resume.txt', 'signed the Dunnet Head coast book', 'left without signing')
        with self.assertRaisesRegex(ValueError, 'out of order'):
            self.audit()

    def test_missing_tiles(self):
        self.change('drive-save.txt', 'missing-centre frames 0', 'missing-centre frames 1')
        with self.assertRaisesRegex(ValueError, 'missing tiles'):
            self.audit()

    def test_no_fast_forward(self):
        self.change('drive-save.txt', 'render every 1 simulation frames', 'render every 10 simulation frames')
        with self.assertRaisesRegex(ValueError, 'full packaged replay'):
            self.audit()

    def test_reload_gap(self):
        file = self.path/'trace-resume.csv'
        with file.open(newline='') as f:
            rows = list(csv.DictReader(f))
        rows[0]['x'] = str(float(rows[0]['x'])+20)
        with file.open('w',newline='') as f:
            w = csv.DictWriter(f, fieldnames=rows[0].keys())
            w.writeheader()
            w.writerows(rows)
        with self.assertRaisesRegex(ValueError, 'discontinuity'):
            self.audit()

    def test_memory_must_match_the_log(self):
        log = self.path/'drive-save.txt'
        reported = re.search(r'peak phys_footprint (\d+) bytes', log.read_text())[1]
        self.change(log.name, reported, '1')
        with self.assertRaisesRegex(ValueError, 'memory peaks disagree'):
            self.audit()

    def test_resource_capture_cannot_be_truncated(self):
        file = self.path/'memory-resume.csv'
        file.write_text('\n'.join(file.read_text().splitlines()[:-1])+'\n')
        with self.assertRaisesRegex(ValueError, 'incomplete resource'):
            self.audit()

    def test_fold_in_a_frame_from_the_wrong_preset(self):
        file = self.path/'memory-save.csv'
        lines = file.read_text().splitlines()
        lines[15] = (REPORTS/'touring'/file.name).read_text().splitlines()[15]
        file.write_text('\n'.join(lines)+'\n')
        with self.assertRaisesRegex(ValueError, 'unexpected ray geometry'):
            self.audit()

    def test_resource_samples_must_follow_the_driver(self):
        file = self.path/'memory-resume.csv'
        lines = file.read_text().splitlines()
        row = lines[48].split(',')
        row[1] = str(float(row[1]) + .25)
        lines[48] = ','.join(row)
        file.write_text('\n'.join(lines)+'\n')
        with self.assertRaisesRegex(ValueError, 'off route'):
            self.audit()

    def test_dropped_interval(self):
        file = self.path/'slow.csv'
        rows = file.read_text().splitlines()
        file.write_text('\n'.join(rows[:-1])+'\n')
        with self.assertRaisesRegex(ValueError, 'timing mismatch'):
            self.audit()


if __name__ == '__main__':
    unittest.main()
