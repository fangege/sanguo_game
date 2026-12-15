# Assemble GCC x64 MS-ABI output with LLVM's COFF backend.
import ctypes as c,sys,re
L=c.CDLL('libLLVM.so.19.1')
p=c.c_void_p;s=c.c_char_p;u=c.c_int
def call(name,r,*args):
 f=getattr(L,'LLVM'+name);f.restype=r
 return f(*args)
for a in ['TargetInfo','Target','TargetMC','AsmParser','AsmPrinter']:call('InitializeX86'+a,None)
triple=b'x86_64-pc-windows-msvc'
err=s();tar=p()
assert call('GetTargetFromTriple',u,triple,c.byref(tar),c.byref(err))==0
tm=p(call('CreateTargetMachine',p,tar,triple,b'generic',b'',2,0,0))
m=p(call('ModuleCreateWithName',p,b'game'))
call('SetTarget',None,m,triple)
src=open(sys.argv[1]).read()
asm=[]
for l in src.splitlines():
 t=l.strip()
 if t.startswith('.comm'):
  a,b,k=t.split()[1].split(',');l=f'.bss\n.balign {k}\n{a}:\n.zero {b}'
 if t.startswith(('.file','.type','.size','.ident','.section\t.note','.hidden','.local')):continue
 if t.startswith('.section') and '.rodata' in t:l='.section .rdata,"dr"'
 if t.startswith('.string'):l=l.replace('.string','.asciz')
 asm.append(l.replace('@PLT',''))
txt=('\n'.join(asm)+'\n').encode()
call('SetModuleInlineAsm2',None,m,txt,c.c_size_t(len(txt)))
if call('TargetMachineEmitToFile',u,tm,m,sys.argv[2].encode(),1,c.byref(err)):raise Exception(err.value)
