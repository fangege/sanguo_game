.section .rdata,"dr"
.globl heights,ground,letters,portraits
heights:
.incbin "out/height"
ground:
.incbin "out/land"
letters:
.incbin "out/font"
portraits:
.incbin "out/portraits"
