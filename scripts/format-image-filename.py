#!/usr/bin/env python3
# -*- coding: utf-8 -*-
# ZHOU Cheng <c.zhou@live.com>
# Rename images to IMG_YYYYMMDD_hhmmss, adding a numeric suffix on collision.

import argparse
import datetime
import os
import re
import sys


def get_image_format_filename(file_path, image_time, file_extension):
    file_name = 'IMG_{}.{}'.format(image_time.strftime('%Y%m%d_%H%M%S'), file_extension)
    if not os.path.lexists(os.path.join(file_path, file_name)):
        return file_name
    n = 1
    while True:
        file_name = 'IMG_{}_{}.{}'.format(image_time.strftime('%Y%m%d_%H%M%S'), n, file_extension)
        if not os.path.lexists(os.path.join(file_path, file_name)):
            return file_name
        n += 1


def rename_file_by_time(file_path, old_name, image_time):
    file_extension = old_name.rsplit('.', 1)[-1]
    new_name = get_image_format_filename(file_path, image_time, file_extension)
    os.rename(os.path.join(file_path, old_name), os.path.join(file_path, new_name))
    print('{} 重命名成 {}'.format(old_name, new_name))


def format_image_filename(file_path, file_name):
    image_path = os.path.join(file_path, file_name)
    if not os.path.isfile(image_path):
        return

    match = re.match(r'(?:wx_camera_|mmexport|microMsg\.)([0-9]{10})(?:[0-9]{3})?(?![0-9])', file_name)
    try:
        if match:
            image_time = datetime.datetime.fromtimestamp(int(match[1]))
        elif re.match(r'微信图片_[0-9]{14}(?![0-9])', file_name):
            image_time = datetime.datetime.strptime(file_name[5:19], '%Y%m%d%H%M%S')
        else:
            return
    except (ValueError, OverflowError, OSError):
        print(f'日期无效，跳过 {file_name}', file=sys.stderr)
        return
    rename_file_by_time(file_path, file_name, image_time)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('directory', nargs='?', default='.')
    directory = parser.parse_args().directory
    if not os.path.isdir(directory):
        parser.error(f'目录不存在或不是目录: {directory}')
    for filename in os.listdir(directory):
        format_image_filename(directory, filename)
