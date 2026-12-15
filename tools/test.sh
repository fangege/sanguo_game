set -eu
mkdir -p out
node tools/art.cjs
sed 's/\.section .rdata,"dr"/.section .rodata/' tools/assets.S > out/assets.S
gcc -O2 -Iout -DTEST -fshort-wchar -no-pie src/game.c out/assets.S -o out/play -Wl,-z,noexecstack -l:libGL.so.1 -l:libEGL.so.1
EGL_PLATFORM=surfaceless out/play
for i in view close encounter report;do convert -size 1360x820 -depth 8 rgba:out/$i.raw -alpha off -resize 820 out/$i.png;done
