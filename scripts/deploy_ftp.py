#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
RecordLife 官网一键部署脚本：将 docs/website/index.html 通过 FTP 上传到服务器。

凭据安全：脚本本身不含任何主机/账号/密码。
读取顺序：环境变量 FTP_HOST / FTP_USER / FTP_PASS（可选 FTP_REMOTE_DIR）
       > 本地配置文件 deploy-ftp.local.json（已 .gitignore，绝不入库）。

deploy-ftp.local.json 格式：
  {
    "host": "服务器IP",
    "user": "FTP账号",
    "password": "FTP密码",
    "remote_dir": "/"          // 远程目录，可选，默认 FTP 根目录
  }

用法：
  python scripts/deploy_ftp.py            # 读本地配置（默认主动模式，适合本机直连）
  python scripts/deploy_ftp.py --pasv     # 改用被动模式（服务器需放行被动端口段）
  python scripts/deploy_ftp.py -f 本地文件路径   # 自定义配置文件
"""
import json
import os
import sys
import pathlib
from ftplib import FTP, error_perm

ROOT = pathlib.Path(__file__).resolve().parent.parent
LOCAL_FILE = ROOT / 'docs' / 'website' / 'index.html'
LOCAL_CFG = ROOT / 'deploy-ftp.local.json'


def load_cfg(custom: str | None):
    cfg = {}
    # 1) 本地配置文件（含用户指定）
    path = pathlib.Path(custom) if custom else LOCAL_CFG
    if path.exists():
        cfg.update(json.loads(path.read_text(encoding='utf-8')))
    # 2) 环境变量优先（覆盖配置）
    for k, env in (('host', 'FTP_HOST'), ('user', 'FTP_USER'), ('password', 'FTP_PASS'), ('remote_dir', 'FTP_REMOTE_DIR')):
        if os.environ.get(env):
            cfg[k] = os.environ[env]
    return cfg


def main():
    args = sys.argv[1:]
    custom = None
    pasv = False
    if '--pasv' in args:
        pasv = True
        args.remove('--pasv')
    if args and args[0] in ('-f', '--file') and len(args) > 1:
        custom = args[1]
    cfg = load_cfg(custom)
    missing = [k for k in ('host', 'user', 'password') if not cfg.get(k)]
    if missing:
        print(f'缺少凭据: {", ".join(missing)}')
        print('请在 deploy-ftp.local.json 填写（gitignore 本地文件）或设置环境变量 FTP_HOST/FTP_USER/FTP_PASS。')
        sys.exit(1)
    if not LOCAL_FILE.exists():
        print(f'找不到待上传文件: {LOCAL_FILE}')
        sys.exit(1)

    remote_dir = (cfg.get('remote_dir') or '/').rstrip('/')
    target = f'{remote_dir}/index.html'

    print(f'连接 {cfg["host"]}:21 以 {cfg["user"]} …')
    ftp = FTP()
    ftp.connect(cfg['host'], 21, timeout=20)
    ftp.login(cfg['user'], cfg['password'])
    print('登录成功:', ftp.getwelcome())

    # 数据通道模式：默认主动模式（多数家用/办公网络可直连）；--pasv 切换被动
    ftp.set_pasv(pasv)
    print('数据通道模式:', '被动 PASV' if pasv else '主动 ACTIVE')

    # 确保远程目录存在（逐级 mkdir，已存在则忽略）
    if remote_dir not in ('', '/'):
        cur = []
        for part in remote_dir.split('/'):
            if not part:
                continue
            cur.append(part)
            try:
                ftp.mkd('/'.join(cur))
            except error_perm:
                pass  # 已存在
        ftp.cwd(remote_dir)
    print(f'当前远程目录: {ftp.pwd()}')

    with open(LOCAL_FILE, 'rb') as f:
        ftp.storbinary(f'STOR {target.split("/")[-1]}', f)

    # 校验：列目录确认
    print('上传完成，远程目录内容:')
    for line in ftp.nlst():
        print('  -', line)
    ftp.quit()
    print('[OK] 部署成功 ->', target)


if __name__ == '__main__':
    main()
