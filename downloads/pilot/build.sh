#!/usr/bin/env bash
# Builds pilot.mp4 (1080x1920, ~59s) from the keyframes: slow zoom/pan per cut, subtitles, synthetic ambience.
# If line_seoyeon.mp3 / line_doyun.mp3 exist here, they are mixed in at the dialogue timings.
set -euo pipefail
cd "$(dirname "$0")"
G=/usr/share/fonts/truetype/nanum/NanumGothicBold.ttf
M=/usr/share/fonts/truetype/nanum/NanumMyeongjoBold.ttf
FPS=30; W=1080; H=1920
mkdir -p build

# clip <name> <img> <seconds> <zoom expr> <x expr> <y expr> [drawtext filters]
clip() {
  local n=$1 img=$2 d=$3 z=$4 x=$5 y=$6 txt=${7:-}
  local f=$((d*FPS))
  ffmpeg -y -v error -loop 1 -i "$img" -t "$d" -vf \
"scale=2160:3870,zoompan=z='$z':x='$x':y='$y':d=$f:s=${W}x${H}:fps=$FPS,eq=saturation=0.85:contrast=1.05,vignette=PI/5,fade=t=in:d=0.5,fade=t=out:st=$(echo "$d-0.5"|bc):d=0.5${txt:+,$txt}" \
    -c:v libx264 -pix_fmt yuv420p -r $FPS "build/$n.mp4"
}
sub() { # sub <text> <start> <end>
  echo "drawtext=fontfile=$G:text='$1':fontcolor=white:fontsize=58:borderw=4:bordercolor=black@0.8:x=(w-tw)/2:y=h*0.78:enable='between(t,$2,$3)'"
}

# Title card
ffmpeg -y -v error -f lavfi -i "color=c=black:s=${W}x${H}:d=4:r=$FPS" -vf \
"drawtext=fontfile=$M:text='잿빛 겨울,':fontcolor=white:fontsize=96:x=(w-tw)/2:y=h*0.42,\
drawtext=fontfile=$M:text='거짓된 약속':fontcolor=white:fontsize=96:x=(w-tw)/2:y=h*0.42+130,\
drawtext=fontfile=$G:text='제1화':fontcolor=0xB0B0B0:fontsize=44:x=(w-tw)/2:y=h*0.42+290,\
fade=t=in:d=0.8,fade=t=out:st=3.3:d=0.7" -c:v libx264 -pix_fmt yuv420p build/00_title.mp4

clip 01 cut1.png 8 'min(1+0.0009*on,1.25)' 'iw/2-iw/zoom/2' 'ih/2-ih/zoom/2' \
  "drawtext=fontfile=$G:text='1951년 겨울, 전선 인근':fontcolor=white@0.9:fontsize=48:borderw=3:bordercolor=black:x=(w-tw)/2:y=h*0.12:enable='between(t,1,6.5)'"
clip 02 cut2.png 8 'min(1+0.0012*on,1.3)' 'iw*0.62-iw/zoom/2' 'ih*0.32-ih/zoom/2' "$(sub '…여기가 어디예요?' 3 6.5)"
clip 03 cut3.png 7 'min(1+0.0014*on,1.3)' 'iw*0.45-iw/zoom/2' 'ih*0.5-ih/zoom/2'
clip 04 cut4.png 10 'min(1+0.0016*on,1.45)' 'iw*0.68-iw/zoom/2' 'ih*0.42-ih/zoom/2' \
  "$(sub '기억 안 나? 서연아…' 4 6.3),$(sub '넌 내 아내야.' 6.3 9.2)"
clip 05 cut5.png 9 'max(1.25-0.0009*on,1)' 'iw/2-iw/zoom/2' 'ih*0.45-ih/zoom/2'
clip 06 cut6.png 9 'min(1+0.0018*on,1.45)' 'iw*0.78-iw/zoom/2' 'ih*0.68-ih/zoom/2'

# End card
ffmpeg -y -v error -f lavfi -i "color=c=black:s=${W}x${H}:d=4:r=$FPS" -vf \
"drawtext=fontfile=$M:text='그녀의 주머니 속 군번줄.':fontcolor=white:fontsize=64:x=(w-tw)/2:y=h*0.44,\
drawtext=fontfile=$M:text='그는 무엇을 숨기고 있나.':fontcolor=white:fontsize=64:x=(w-tw)/2:y=h*0.44+100,\
drawtext=fontfile=$G:text='2화에서 계속':fontcolor=0xC03030:fontsize=48:x=(w-tw)/2:y=h*0.44+260,\
fade=t=in:d=0.6" -c:v libx264 -pix_fmt yuv420p build/07_end.mp4

ls build/0*.mp4 | sed "s/^/file '/;s/$/'/;s/build\///" > build/list.txt
ffmpeg -y -v error -f concat -safe 0 -i build/list.txt -c copy build/video.mp4
T=$(ffprobe -v error -show_entries format=duration -of csv=p=0 build/video.mp4)

# Ambience: wind (brown noise), siren in cut 1, distant booms in cuts 1/5, low drone on the ending.
# Timeline: title 0-4, cut1 4-12, cut2 12-20, cut3 20-27, cut4 27-37, cut5 37-46, cut6 46-55, end 55-59.
boom='0.9*sin(2*PI*45*t)*exp(-3*t)'
ffmpeg -y -v error \
  -f lavfi -i "anoisesrc=c=brown:a=0.5:d=$T,lowpass=f=500,volume=0.35" \
  -f lavfi -i "aevalsrc='0.08*sin(2*PI*(520*t+90*sin(2*PI*0.2*t)/(2*PI*0.2)))':d=7,afade=t=in:d=2,afade=t=out:st=5:d=2,adelay=4500|4500" \
  -f lavfi -i "aevalsrc='$boom':d=2,adelay=9000|9000" \
  -f lavfi -i "aevalsrc='$boom':d=2,adelay=39000|39000" \
  -f lavfi -i "aevalsrc='$boom':d=2,adelay=43000|43000" \
  -f lavfi -i "aevalsrc='0.12*sin(2*PI*55*t)':d=13,afade=t=in:d=3,afade=t=out:st=10:d=3,adelay=46000|46000" \
  -filter_complex "[0][1][2][3][4][5]amix=inputs=6:normalize=0,alimiter[a]" -map "[a]" -ac 2 -ar 48000 build/amb.wav

AUD=(-i build/amb.wav); MIX="[1]"; N=1; DEL=""
add_line() { # file delay_ms
  [[ -f $1 ]] || return 0
  AUD+=(-i "$1"); N=$((N+1)); DEL+="[$N]adelay=$2|$2,volume=1.6[l$N];"; MIX+="[l$N]"
}
add_line line_seoyeon.mp3 15000
add_line line_doyun.mp3 31000
ffmpeg -y -v error -i build/video.mp4 "${AUD[@]}" -filter_complex \
  "${DEL}${MIX}amix=inputs=$N:normalize=0,alimiter,afade=t=out:st=$(echo "$T-1.5"|bc):d=1.5[a]" \
  -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k -shortest pilot.mp4
ffprobe -v error -show_entries format=duration -of csv=p=0 pilot.mp4
