#!/usr/bin/env bash
# Xuất Video 3 bản 4K (3840x2160, 60fps).
# Cần chạy trước:  .venv/bin/python scripts/dung_video3.py --4k   (nguồn 4K trong public/v3_4k)
# Render chia 4 phần (phần đã xong thì bỏ qua → chạy lại được nếu bị ngắt), rồi ghép + chuẩn hóa tiếng.
# Kết quả: out/video3-4k.mp4 (chất lượng cao) và out/video3-4k-dang-mxh.mp4 (nhẹ hơn, để đăng)
set -euo pipefail
cd "$(dirname "$0")/.."
ID=Video3-GlobalGate-SuKien
TONG=$(node -e "const d=require('./src/video3/data.json');console.log(Math.ceil(d.tongGiay*60))")
PHAN=4
mkdir -p out/.v3_4k
DS=out/.v3_4k/ds.txt
: > "$DS"
for i in $(seq 0 $((PHAN - 1))); do
  A=$((TONG * i / PHAN)); B=$((TONG * (i + 1) / PHAN - 1))
  F=out/.v3_4k/phan$i.mp4
  if [ ! -s "$F.xong" ]; then
    echo "Render phần $((i + 1))/$PHAN: khung $A–$B"
    npx remotion render src/index.ts $ID "$F" --scale=2 --frames=$A-$B --crf=16 --x264-preset=medium \
      --concurrency=4 --props='{"thuMuc":"v3_4k"}' --muted
    echo ok > "$F.xong"
  fi
  echo "file 'phan$i.mp4'" >> "$DS"
done
if [ ! -s out/.v3_4k/loi.wav ]; then
  npx remotion render src/index.ts $ID out/.v3_4k/loi.wav --codec=wav --props='{"thuMuc":"v3_4k"}'
fi
ffmpeg -v error -y -f concat -safe 0 -i "$DS" -i out/.v3_4k/loi.wav \
  -map 0:v -map 1:a -af "loudnorm=I=-16:TP=-1.5:LRA=11" -c:v copy -c:a aac -b:a 256k \
  -movflags +faststart out/video3-4k.mp4
ffmpeg -v error -y -i out/video3-4k.mp4 -c:v libx264 -preset slow -b:v 30M -maxrate 40M -bufsize 60M \
  -c:a copy -movflags +faststart out/video3-4k-dang-mxh.mp4
echo "Xong: out/video3-4k.mp4 + out/video3-4k-dang-mxh.mp4"
