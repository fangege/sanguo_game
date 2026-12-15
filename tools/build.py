from pathlib import Path
import subprocess as sp
def run(command):sp.run(command.split(),check=True)
Path('out').mkdir(exist_ok=True)
run('python3 tools/land.py')
run('node tools/art.cjs')
run('gcc -S -std=c11 -O2 -mabi=ms -fpie -ffreestanding -fshort-wchar -fno-stack-protector -mno-red-zone -fno-asynchronous-unwind-tables -fno-jump-tables -Iout src/game.c -o out/game.s')
for name,source in [('game','out/game.s'),('assets','tools/assets.S')]:
 run('python3 tools/assemble.py '+source+' out/'+name+'.obj')
dlls={
'kernel32':'GetTickCount GetModuleHandleW GetEnvironmentVariableW CreateFileW ReadFile WriteFile CloseHandle ExitProcess',
'user32':'SetProcessDPIAware GetSystemMetrics MessageBoxW LoadCursorW RegisterClassW CreateWindowExW ShowWindow GetMessageW TranslateMessage DispatchMessageW DefWindowProcW InvalidateRect GetClientRect EndPaint ScreenToClient BeginPaint SetCapture ReleaseCapture SetTimer PostQuitMessage GetDC',
'gdi32':'ChoosePixelFormat SetPixelFormat SwapBuffers',
'opengl32':'wglCreateContext wglMakeCurrent glViewport glClearColor glClear glEnable glDisable glEnableClientState glVertexPointer glColorPointer glTexCoordPointer glDrawArrays glBindTexture glTexParameteri glTexImage2D glBlendFunc'}
for lib,names in dlls.items():
 stem='out/'+lib
 Path(stem+'.def').write_text('LIBRARY '+lib+'.dll\nEXPORTS\n'+'\n'.join(names.split())+'\n')
 Path(stem+'.s').write_text(''.join('.globl '+n+'\n'+n+':\nret\n' for n in names.split()))
 run('python3 tools/assemble.py '+stem+'.s '+stem+'.obj')
 run('ld -mi386pep --shared --out-implib '+stem+'.a -o '+stem+'-exports.dll '+stem+'.obj '+stem+'.def')
run('ld -mi386pep --subsystem windows --nxcompat --dynamicbase -s -e entry -o out/SanGuo-M2.1.exe out/game.obj out/assets.obj out/kernel32.a out/user32.a out/gdi32.a out/opengl32.a')
