#!/bin/sh
# 生成 AAC 死循环的复现素材 drums.wav（20 秒单声道 44.1 kHz 鼓点），和镜坊测试里 mediatest.Drums(ctx, "drums.wav", 120, 0.3, 20, 0) 的 ffmpeg 命令一字不差。
# FFmpeg 9.1 原版把它编成单声道 44.1 kHz 192k AAC 会一直卡住。
# 用法：FFMPEG=<ffmpeg 路径> sh tests/make-drums.sh（在当前目录产出 drums.wav）
set -eu
FFMPEG="${FFMPEG:?要设 FFMPEG}"
"$FFMPEG" \
  '-hide_banner' \
  '-y' \
  '-nostdin' \
  '-f' \
  'lavfi' \
  '-i' \
  'aevalsrc=exprs='\''st(0\,t-0.300);st(1\,ld(0)-0.500*floor(ld(0)/0.500));gte(ld(0)\,0)*0.8*sin(2*PI*60*ld(1))*exp(-15*ld(1))'\'':s=44100:d=20.000' \
  '-f' \
  'lavfi' \
  '-i' \
  'aevalsrc=exprs='\''st(0\,t-0.300);st(1\,ld(0)-0.500*floor(ld(0)/0.500));st(2\,floor(ld(0)/0.500));gte(ld(0)\,0)*eq(mod(ld(2)\,2)\,1)*exp(-20*ld(1))*(0.5*(2*random(0)-1)+0.3*sin(2*PI*190*ld(1)))'\'':s=44100:d=20.000' \
  '-f' \
  'lavfi' \
  '-i' \
  'aevalsrc=exprs='\''st(0\,t-0.300-0.500/2);st(1\,ld(0)-0.500*floor(ld(0)/0.500));gte(ld(0)\,0)*0.7*(2*random(0)-1)*exp(-60*ld(1))'\'':s=44100:d=20.000' \
  '-f' \
  'lavfi' \
  '-i' \
  'aevalsrc=exprs='\''st(0\,t-0.300);st(3\,ld(0)-2.000*floor(ld(0)/2.000));st(4\,mod(floor(ld(0)/2.000)\,4));st(5\,if(eq(ld(4)\,0)\,130.8\,if(eq(ld(4)\,1)\,146.8\,if(eq(ld(4)\,2)\,138.6\,123.5))));gte(ld(0)\,0)*0.12*(sin(2*PI*1*ld(5)*ld(3))/1+sin(2*PI*2*ld(5)*ld(3))/2+sin(2*PI*3*ld(5)*ld(3))/3+sin(2*PI*4*ld(5)*ld(3))/4+sin(2*PI*5*ld(5)*ld(3))/5+sin(2*PI*6*ld(5)*ld(3))/6)*min(1\,ld(3)/0.01)*min(1\,(2.000-ld(3))/0.01)'\'':s=44100:d=20.000' \
  '-filter_complex' \
  '[2:a]highpass=f=7000,highpass=f=7000[h];[0:a][1:a][h][3:a]amix=inputs=4:normalize=0,volume='\''if(lt(t\,0.000)\,0.3\,1)'\'':eval=frame,alimiter=limit=0.95[a]' \
  '-map' \
  '[a]' \
  '-ac' \
  '1' \
  '-c:a' \
  'pcm_s16le' \
  'drums.wav'
