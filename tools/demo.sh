set -euo pipefail
EGL_PLATFORM=surfaceless out/play record | ffmpeg -loglevel error -y -f rawvideo -pix_fmt rgba -s 1360x820 -r 30 -i pipe:0 -c:v libx264 -crf 17 -vf format=yuv420p -preset veryfast -movflags +faststart out/M2.1-30.mp4
