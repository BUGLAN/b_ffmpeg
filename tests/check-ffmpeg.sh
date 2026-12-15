#!/bin/sh
# 从镜坊仓库 scripts/check-ffmpeg.sh（提交 279f149f）原样复制，b_ffmpeg 的 Windows 构建流程用它在 Windows 上核对组件。

# 检查打包要带的 FFmpeg 够不够镜坊用：版本 9.0 以上（动图 WebP 要 9.0 的解码器、拆包器），外部库和下面每一个编码器、
# 解码器、滤镜、封装 / 拆包格式都在，同目录有 ffprobe；macOS 上只链接系统库（otool -L 只有 /usr/lib、/System）。
# 缺一项就列出来并退出 1。打包、跑测试前由 Taskfile 调用。
# 用法：scripts/check-ffmpeg.sh <ffmpeg 路径>
#
# 清单来自代码、测试和内置技能文档里的 ffmpeg 参数（internal/、cmd/reelsmith-compositor/src、tests、internal/skills/builtin）。
# 加了新用法时把用到的组件补进来。
set -eu
ff="${1:?用法：check-ffmpeg.sh <ffmpeg 路径>}"
[ -f "$ff" ] || { echo "找不到 ffmpeg：$ff" >&2; exit 1; }

miss=""
add() { miss="$miss
  $1"; }

ver="$("$ff" -hide_banner -version | tr -d '\r' | sed -n '1s/^ffmpeg version n\{0,1\}\([0-9][0-9]*\)\..*/\1/p')"
if [ -z "$ver" ]; then
  add "版本：认不出 $("$ff" -hide_banner -version | head -1)"
elif [ "$ver" -lt 9 ]; then
  add "版本：要 9.0 以上，现在是 $("$ff" -hide_banner -version | head -1)"
fi

# 外部库：libx264（H.264 导出要 --enable-gpl）、libmp3lame、libvpx、libdav1d 在下面的编解码器里查；
# 烧字幕的 subtitles 要 libass，drawtext 要 libfreetype、libharfbuzz（configure 的 drawtext_filter_deps），
# 从右往左的文字要 libfribidi；防抖要 libvidstab，变调要 librubberband。
conf="$("$ff" -hide_banner -buildconf | tr -d '\r')"
for o in gpl libx264 libmp3lame libvpx libdav1d libass libfreetype libharfbuzz libfribidi libwebp libvidstab librubberband '(lib)?fontconfig'; do
  echo "$conf" | grep -Eq -- "--enable-$o\$" || add "configure：没有 --enable-$o"
done

# 名字表：-encoders 等的输出里第二列是名字（拆包 / 封装格式可能是逗号连起来的几个）。
names() { "$ff" -hide_banner "$1" 2>/dev/null | tr -d '\r' | awk '/^ *-+$/ {p=1; next} p && NF>1 {print $2}' | tr ',' '\n'; }
fmts() { "$ff" -hide_banner "$1" 2>/dev/null | tr -d '\r' | awk '/^ *--+$/ {p=1; next} p && NF>1 {print $2}' | tr ',' '\n'; }
need() {
  kind="$1"; list="$2"; shift 2
  for n in "$@"; do
    echo "$list" | grep -qx -- "$n" || add "$kind：$n"
  done
}

need 编码器 "$(names -encoders)" \
  libx264 libmp3lame libvpx libvpx-vp9 aac prores_ks png mjpeg pcm_s16le rawvideo subrip srt mov_text gif ffv1 mpeg4
need 解码器 "$(names -decoders)" \
  h264 hevc vp8 vp9 libvpx libvpx-vp9 libdav1d prores gif webp webp_anim png mjpeg mpeg4 ffv1 rawvideo \
  aac mp3 opus pcm_s16le subrip mov_text ass webvtt
need 滤镜 "$("$ff" -hide_banner -filters 2>/dev/null | tr -d '\r' | awk 'NF>2 && $1 ~ /^[.TSC|]+$/ {print $2}')" \
  scale format pad crop fps setsar concat xstack showinfo signalstats metadata select split drawbox drawtext subtitles \
  palettegen paletteuse geq eq curves lut3d haldclut vidstabdetect vidstabtransform unsharp \
  loudnorm ebur128 astats atempo aresample aformat adelay apad volume amix asetnsamples afade alimiter highpass tremolo silencedetect \
  bass equalizer treble acompressor afftdn aecho lowpass sidechaincompress asplit rubberband \
  acrossfade areverse asetpts asetrate atrim \
  color anullsrc sine aevalsrc gradients testsrc testsrc2 smptebars mandelbrot haldclutsrc
need 封装格式 "$(fmts -muxers)" \
  mov mp4 matroska webm gif webp image2 image2pipe rawvideo f32le wav srt framecrc null nut
need 拆包格式 "$(fmts -demuxers)" \
  mov matroska webm gif webp_anim webp_pipe image2 image2pipe concat rawvideo f32le wav srt nut
need 输入设备 "$(fmts -devices)" lavfi

if [ "$(uname -s)" = Darwin ]; then
  need 编码器 "$(names -encoders)" h264_videotoolbox
  libs="$(otool -L "$ff" | tail -n +2 | awk '{print $1}' | grep -v -e '^/usr/lib/' -e '^/System/' || true)"
  for l in $libs; do add "动态库：链接了系统以外的 $l"; done
fi

dir="$(dirname "$ff")"
case "$ff" in *.exe) probe="$dir/ffprobe.exe" ;; *) probe="$dir/ffprobe" ;; esac
[ -f "$probe" ] || add "同目录没有 ffprobe：$probe"

if [ -n "$miss" ]; then
  echo "FFmpeg 不全（$ff）：$miss" >&2
  exit 1
fi
echo "FFmpeg 检查通过：$("$ff" -hide_banner -version | head -1 | tr -d '\r')"
