# Toolbox

Linux 运维脚本、常用命令和带自定义插件的 Caddy 镜像。以下相对路径均从仓库根目录开始。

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

[Caddy 工作流](.github/workflows/caddy.yml) 在 PR 修改镜像目录或相关工作流时验证构建。推送到 `main` 且 `images/caddy/` 有变更时，[构建工作流](.github/workflows/build-image.yml) 按版本号发布镜像，不发布 `latest` 标签。

## 脚本

### 用户工具

| 脚本                                           | 用法                                                                                                                     |
| ---------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| [图片重命名](scripts/format-image-filename.py) | `python3 scripts/format-image-filename.py [目录]` 根据微信图片文件名中的时间原地重命名。省略目录时处理当前目录，不递归。 |
| [PyPI 镜像](scripts/set-pypi-mirror.sh)        | `./scripts/set-pypi-mirror.sh` 将当前用户的 pip 默认源设为腾讯云。添加 `--mirror aliyun` 可改用阿里云。                  |

### 系统管理

以下脚本需要 root 权限。执行前请查看脚本，确认适用的系统和将要修改的配置。

| 脚本                                                            | 适用环境与操作                                                                                                                                            |
| --------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [创建并启用 swap](scripts/create-and-mount-swap-file.sh)        | Linux。新建时为 `/swapfile` 分配 8 GiB，已有可识别的 swap 文件会复用。启用后检查并补充 `/etc/fstab` 条目。                                                |
| [安装 Nginx Stable](scripts/install-nginx-stable.sh)            | Ubuntu。校验官方签名密钥，配置 nginx.org 稳定版软件源和 APT 优先级，再安装 Nginx。                                                                        |
| [编译安装 Python](scripts/install-python.sh)                    | 使用 APT、DNF 或 YUM 安装依赖。交互输入的路径是源码构建目录，安装使用 `make altinstall`，默认前缀为 `/usr/local`。DNF 和 YUM 分支还会请求更新系统软件包。 |
| [清理 Ubuntu 软件包](scripts/prune-ubuntu.sh)                   | 自动确认卸载 `ubuntu-advantage-tools` 和 `snapd`，并在配置存在时关闭 MOTD 新闻。依赖 Snap 应用的主机请跳过。                                              |
| [禁用透明大页](scripts/ubuntu-disable-transparent-hugepages.sh) | 需要 `update-rc.d`。默认安装开机脚本，重启后生效。传入 `start` 可立即修改当前系统设置。                                                                   |
| [启用 BBR](scripts/ubuntu-enable-BBR.sh)                        | Ubuntu，内核需支持 BBR。按需加载 `tcp_bbr`，写入并应用 `fq` 和 BBR 配置。                                                                                 |

## 常用命令

### npm 镜像

将当前用户的 npm 默认源设为腾讯云，并查看生效的地址。

```sh
npm config set registry https://mirrors.cloud.tencent.com/npm/ --location=user
npm config get registry
```

删除用户级设置后，npm 会按其余配置或默认值选择源。

```sh
npm config delete registry --location=user
```

### Debian 和 Ubuntu

| 操作                      | 命令                                          |
| ------------------------- | --------------------------------------------- |
| 设置上海时区（systemd）   | `sudo timedatectl set-timezone Asia/Shanghai` |
| 选择默认编辑器            | `sudo update-alternatives --config editor`    |
| 更新软件包索引并升级      | `sudo apt update && sudo apt upgrade`         |
| 启用 Ubuntu Universe 仓库 | `sudo add-apt-repository universe`            |

## 许可

[MIT License](LICENSE)
