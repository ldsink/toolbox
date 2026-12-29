# Toolbox

Linux 运维脚本、常用命令和带自定义插件的 Caddy 镜像。仓库内的脚本和镜像命令均从仓库根目录执行。

技能仓库见 [ldsink/skills](https://github.com/ldsink/skills)。

## Caddy 镜像

[Dockerfile](images/caddy/Dockerfile) 基于 Caddy Alpine 构建，包含腾讯云 DNS、Namecheap DNS、MaxMind 地理位置、forwardproxy 和 caddy-tap 插件。

从 Dockerfile 读取版本，拉取对应的 GHCR 镜像并查看模块列表。

```sh
version=$(sed -n 's/^ARG VERSION=//p' images/caddy/Dockerfile)
image="ghcr.io/ldsink/caddy:$version"
docker pull "$image"
docker run --rm "$image" caddy list-modules
```

[Caddy 工作流](.github/workflows/caddy.yml) 在 PR 修改 `images/caddy/` 或工作流本身时验证构建。推送到 `main` 且 `images/caddy/` 有变更时，按版本号发布镜像，不发布 `latest` 标签。

## Python 和 Node.js 环境管理

使用 [uv](https://docs.astral.sh/uv/getting-started/installation/) 管理 Python 版本、虚拟环境和依赖，使用 [nvm](https://github.com/nvm-sh/nvm#installing-and-updating) 安装和切换 Node.js 版本。以下命令在对应项目的根目录执行，无需 `sudo`。

### Python · uv

已有项目包含 `pyproject.toml` 和 `uv.lock` 时，运行 `uv sync --locked` 按锁文件同步依赖。用 `uv run` 运行项目命令，无需手动激活 `.venv`。

下面的示例在空目录中创建 Python 3.15 项目，添加 `httpx` 依赖并运行示例程序。

```sh
uv python install 3.15
uv init --python 3.15
uv add httpx
uv run main.py
```

需要切换版本时，先确认项目的 `requires-python` 允许该版本，再用 `uv python pin 3.15` 更新 `.python-version`，运行 `uv sync` 同步环境。将 `.python-version`、`pyproject.toml` 和 `uv.lock` 一起提交，方便其他人复现环境。

### Node.js · nvm

已有项目包含 `.nvmrc` 时，首次运行 `nvm install` 安装并切换到指定版本。之后在新终端进入项目时，运行 `nvm use` 切换版本。

新项目尚未指定版本时，安装当前 LTS，并把实际版本号记录到项目的 `.nvmrc` 中。

```sh
nvm install --lts
node --version > .nvmrc
```

将 `.nvmrc` 提交到仓库。依赖安装沿用项目选定的包管理器，例如带有 `package-lock.json` 的 npm 项目使用 `npm ci`。

## 脚本

### 用户工具

[图片重命名](scripts/format-image-filename.py) 根据微信图片文件名中的时间原地重命名文件。建议明确指定目录，省略时处理当前目录，不递归。

```sh
uv run --no-project scripts/format-image-filename.py /path/to/photos
```

### 系统管理

以下脚本需要 root 权限。执行前请查看脚本，确认适用的系统和将要修改的配置。

| 脚本                                                            | 适用环境与操作                                                                                                                                            |
| --------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [创建并启用 swap](scripts/create-and-mount-swap-file.sh)        | Linux。新建时为 `/swapfile` 分配 8 GiB，已有可识别的 swap 文件会复用。启用后检查并补充 `/etc/fstab` 条目。                                                |
| [安装 Nginx Stable](scripts/install-nginx-stable.sh)            | Ubuntu。校验官方签名密钥，配置 nginx.org 稳定版软件源和 APT 优先级，再安装 Nginx。                                                                        |
| [清理 Ubuntu 软件包](scripts/prune-ubuntu.sh)                   | 自动确认卸载 `ubuntu-advantage-tools` 和 `snapd`，并在配置存在时关闭 MOTD 新闻。依赖 Snap 应用的主机请跳过。                                              |
| [禁用透明大页](scripts/ubuntu-disable-transparent-hugepages.sh) | 需要 `update-rc.d`。默认安装开机脚本，重启后生效。传入 `start` 可立即修改当前系统设置。                                                                   |
| [启用 BBR](scripts/ubuntu-enable-BBR.sh)                        | Ubuntu，内核需支持 BBR。按需加载 `tcp_bbr`，写入并应用 `fq` 和 BBR 配置。                                                                                 |

## Debian 和 Ubuntu 常用命令

| 操作                      | 命令                                          |
| ------------------------- | --------------------------------------------- |
| 设置上海时区（systemd）   | `sudo timedatectl set-timezone Asia/Shanghai` |
| 选择默认编辑器            | `sudo update-alternatives --config editor`    |
| 更新软件包索引并升级      | `sudo apt update && sudo apt upgrade`         |
| 启用 Ubuntu Universe 仓库 | `sudo add-apt-repository universe`            |

## 许可

[MIT License](LICENSE)
