# b_ffmpeg

镜坊（Reelsmith）自带的 FFmpeg 构建。二进制和对应的源码都放在 Releases 里。

## ffmpeg-9.1-r1（macOS arm64）

macOS Apple Silicon 的 ffmpeg、ffprobe，FFmpeg 9.1，静态链接，只依赖系统库（`otool -L` 只有 /usr/lib 和 /System），最低 macOS 11.0。

### 和 FFmpeg 9.1 正式版的区别

打上了 FFmpeg master 的两个提交，它们还没进 release/9.1：

- `8876f61947` avcodec/aacenc: Use the right element type when restoring coefficients
- `72844226eb` avcodec/aacenc: bound the frame re-encode loop（9.1 的 AAC 编码器编某些单声道 44.1 kHz 192k 的声音会死循环）

### 打开的外部库

libx264、libvpx、libdav1d、libmp3lame、libopus、libwebp、libass、libfreetype、libharfbuzz、libfribidi、fontconfig、libvidstab、librubberband、libsoxr、libxml2、openssl，VideoToolbox 照默认开着。configure 是 `--enable-gpl --enable-version3`，没有 `--enable-nonfree`。

### 怎么编的

用 [markus-perl/ffmpeg-build-script](https://github.com/markus-perl/ffmpeg-build-script) 的提交 `987eb3ece18622fd115a0a4232d7b2ea6e5e1cfe` 编，依赖库的版本和校验值都由它固定。和它原样不同的地方：

- 它把 GPL 库放在 `--enable-gpl-and-non-free` 后面，那个开关会加 `--enable-nonfree`；这里删掉了加 `--enable-nonfree` 的那一行，关掉了 fdk-aac。
- FFmpeg 源码换成打好上面两个补丁的 9.1。
- 关掉了用不上的库，meson、ninja 装在构建目录自己的虚拟环境里。

Release 里附带：构建脚本 `build-ffmpeg-macos.sh`、两个补丁、打好补丁的 FFmpeg 源码包 `ffmpeg-9.1-r1-source.tar.gz`。依赖库的源码按构建脚本里固定的地址和校验值下载。

## ffmpeg-9.1-r1-windows（Windows x64）

Windows x64 的 ffmpeg.exe、ffprobe.exe（还有 ffplay.exe），FFmpeg 9.1，静态链接。源码和 macOS 那份一样：n9.1 打上同样两个 AAC 编码器补丁。

### 怎么编的

照搬 [BtbN/FFmpeg-Builds](https://github.com/BtbN/FFmpeg-Builds) 的 win64 gpl 构建，在本仓库的 GitHub Actions（`.github/workflows/windows.yml`）里编，提交、构建镜像都固定。和原样不同的地方：

- FFmpeg 源码用 `n9.1` 标签，打上 `patches/` 里的两个补丁。
- `windows/btbn-build.patch`：BtbN 的 `build.sh` 允许用 digest 固定构建镜像，并把补丁打到源码上。
- BtbN 的 9.1 变体只是把源码分支换成 release/9.1，依赖和 configure 跟 `win64-gpl` 镜像相同，所以直接用公开的 `win64-gpl` 镜像。

编完在 Windows 机器上验证：跑镜坊的组件检查（`tests/check-ffmpeg.sh`），并用 `tests/make-drums.sh` 生成的素材跑 AAC 死循环的复现命令，要求 10 秒内编完；原来的 BtbN 9.1 构建在同一台机器上会卡住。构建记录见 Release 里的 `BUILD-INFO-windows.txt`。

重编：在 Actions 里手动运行 `windows`，填修订号；产物在 artifact 里，核对后再发 Release。

## 许可证

FFmpeg 和这份构建按 GPL v3 分发，见 FFmpeg 源码包里的 COPYING.GPLv3、LICENSE.md。
