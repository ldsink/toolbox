#!/usr/bin/env python3
# -*- coding: utf-8 -*-
# ZHOU Cheng <c.zhou@live.com>
# Rename images to IMG_YYYYMMDD_hhmmss, adding a numeric suffix on collision.

import argparse
import datetime
import os
import re
import sys
from pathlib import Path


IMAGE_EXTENSIONS = {'.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp', '.heic', '.heif', '.avif', '.tif', '.tiff'}


def image_time(path):
    file_name = path.name
    match = re.match(r'(?:wx_camera_|mmexport|microMsg\.)([0-9]{10})(?:[0-9]{3})?(?![0-9])', file_name)
    try:
        if match:
            return datetime.datetime.fromtimestamp(int(match[1]))
        elif re.match(r'微信图片_[0-9]{14}(?![0-9])', file_name):
            return datetime.datetime.strptime(file_name[5:19], '%Y%m%d%H%M%S')
    except (ValueError, OverflowError, OSError):
        print(f'日期无效，跳过 {file_name}', file=sys.stderr)


def rename_images(directory, dry_run):
    reserved = set()
    for path in sorted(directory.iterdir()):
        if path.suffix.lower() not in IMAGE_EXTENSIONS or path.is_symlink() or not path.is_file():
            continue
        timestamp = image_time(path)
        if timestamp is None:
            continue

        stem = timestamp.strftime('IMG_%Y%m%d_%H%M%S')
        target = directory / (stem + path.suffix)
        n = 1
        while target in reserved or os.path.lexists(target):
            target = directory / f'{stem}_{n}{path.suffix}'
            n += 1

        if dry_run:
            reserved.add(target)
        else:
            path.rename(target)
        print(f'{path.name} -> {target.name}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('directory', nargs='?', type=Path, default='.')
    parser.add_argument('--dry-run', action='store_true', help='仅预览，不重命名文件')
    args = parser.parse_args()
    if not args.directory.is_dir():
        parser.error(f'目录不存在或不是目录: {args.directory}')
    rename_images(args.directory, args.dry_run)
