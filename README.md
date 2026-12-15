# 三国乱世 M2.1

Windows x64 原生三维战场原型。操作见试玩说明。战役逻辑与视图分离，Linux 回放通过 EGL 调用同一套 C 渲染代码，Windows 使用 WGL。

- data/bashu.json 与 data/scenario.json 控制巴蜀地图、道路、阵营和战役数值。修改后需要重建。地图固定为本关尺寸，东部河道的曲线在 tools/land.py 中，水面范围在 src/world.h 中。河道改线时二者需要与 JSON 水格同步。
- tools/art.cjs、world.js 生成格点和单位数据、字库。tools/make.cjs 只提取界面肖像。tools/land.py 生成地形采样和颜色纹理。
- src/game.c 处理选队、指令、寻路与回合。src/space.h 处理相机、坐标、点选和 OpenGL 批量绘制。src/models.h 生成主将、战马、披风和旗帜。src/world.h 生成城关、树冠风动、草、水面和路径。模型通过程序生成，无需 FBX 文件。
- src/win.h 创建原生窗口、WGL 上下文并处理输入、存档。src/demo.h 含选择、攻击、夺关、通关断言和脚本回放。

- src/contact.h 处理遭遇、撤退和随机战斗。src/panel.h 绘制选择面板和战报。

## 构建与回放

Linux x86-64，GCC 14、GNU binutils 2.44（含 i386pep）、libLLVM.so.19.1、Node.js 和 Noto CJK 简体字体、Python 3、Mesa GL/EGL、ImageMagick、FFmpeg 与 libx264。在源码根目录执行

```sh
npm install --no-save @napi-rs/canvas@0.1.100
python3 -m pip install numpy scipy pillow
python3 tools/build.py
bash tools/test.sh
bash tools/demo.sh
```

输出 out/SanGuo-M2.1.exe 和 out/M2.1-30.mp4。交叉构建通过 MS ABI 和 LLVM COFF 汇编器生成 PE，构建时生成的导入库只用于链接。回放按脚本驱动，采样率与实际帧率无关。当前未验证 Windows 显卡、窗口输入和本地存档。


## 项目文档

- [试玩操作](试玩说明.txt)
- [M2.1 主将与遭遇战](docs/M2.1-主将与遭遇战.md)
- [三国乱世单机策略游戏策划案 V0.1](docs/三国乱世_单机策略游戏策划案_V0.1.md)
- [三国乱世单机策略游戏策划案 V0.2](docs/三国乱世_单机策略游戏策划案_V0.2.md)

策划案记录目标设计，当前实现范围以 M2.1 试玩说明为准。
