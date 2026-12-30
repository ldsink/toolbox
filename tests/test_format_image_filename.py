import datetime
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / 'scripts/format-image-filename.py'


class RenameImagesTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.directory = Path(tmp.name)

    def rename(self, *args):
        return subprocess.run([sys.executable, SCRIPT, *args, self.directory],
                              check=True, capture_output=True, text=True)

    def test_preview_matches_sorted_renames_with_collisions(self):
        for index in (2, 1):
            (self.directory / f'微信图片_20261230120000({index}).jpg').write_text(str(index))
        (self.directory / 'IMG_20261230_120000.jpg').write_text('original')
        before = set(self.directory.iterdir())
        preview = self.rename('--dry-run')
        self.assertEqual(set(self.directory.iterdir()), before)
        self.assertEqual(preview.stdout, self.rename().stdout)
        self.assertEqual((self.directory / 'IMG_20261230_120000.jpg').read_text(), 'original')
        for index in (1, 2):
            self.assertEqual((self.directory / f'IMG_20261230_120000_{index}.jpg').read_text(), str(index))

    def test_local_timestamps(self):
        stamp = datetime.datetime.fromtimestamp(1700000000).strftime('%Y%m%d_%H%M%S')
        for name in ('mmexport1700000000000.JPG', 'wx_camera_1700000000.png', 'microMsg.1700000000.webp'):
            (self.directory / name).touch()
        self.rename()
        for ext in ('JPG', 'png', 'webp'):
            self.assertTrue((self.directory / f'IMG_{stamp}.{ext}').is_file())

    def test_skip_invalid_and_unrelated_files(self):
        for name in ('mmexport1700000000', 'mmexport1700000000.jpg.json', '微信图片_20261330120000.jpg', 'other.jpg'):
            (self.directory / name).touch()
        (self.directory / 'mmexport1700000000.jpg').symlink_to('other.jpg')
        before = set(self.directory.iterdir())
        self.assertIn('日期无效', self.rename().stderr)
        self.assertEqual(set(self.directory.iterdir()), before)
