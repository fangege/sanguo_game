# 三国乱世 · 锦官城 M2.8.5

按 C 看成都样板城，按 B 管理府库、委任和运输。蜀吴已可征兵、攻城和扩张。

全图模式下点击右下角「返回」、按 M 或 Esc、向上滚动滚轮均可恢复进入前的镜头。点击战区图或天下图彩色地名可回到局部视角并定位。

Godot 4.7.2 单机三维即时策略原型，使用 OpenGL 兼容渲染。当前地图覆盖巴蜀、荆州、江淮和江东。按 F 从夏口港出征，按 M 右键庐江港体验渡运。点击汉中管理城市，调集武将出征，夺取剑门关、梓潼和成都。

- [M2.6 地图与交通](docs/M2.6-长江东行.md)
- [M2.6.1 山河舆图与方向控制](docs/M2.6.1-山河舆图.md)
- [M2.7 至 M2.8.5 玩法和模型替换](docs/M2.8.5-锦官城.md)
- [试玩操作](试玩说明.txt)
- [城市、部队、战斗与渡运规则](docs/M2.5-主地图.md)
- [M2.1 历史规则](docs/M2.1-主将与遭遇战.md)
- [策划案 V0.1](docs/三国乱世_单机策略游戏策划案_V0.1.md)
- [策划案 V0.2](docs/三国乱世_单机策略游戏策划案_V0.2.md)

## 运行与构建

首次运行先用 Python 3 安装 numpy、scipy、Pillow、fonttools，并安装 Noto Serif CJK 字体。在项目根目录依次执行 python3 tools/terrain.py 、python3 tools/atlas.py 和 python3 tools/chengdu.py 生成地形、底图和模型，再执行 python3 tools/font.py 生成字体子集。使用构建脚本时会自动完成以上步骤，非默认字体路径可用 CJK_FONT 指定。再使用 Godot 4.7.2 导入项目根目录，按 F5 即可运行。Windows 独立导出需要安装同版本 Windows x86_64 模板。使用编辑器的 Win64 预设或在 Linux 上执行下列命令。构建和测试无需外部素材下载。

```sh
bash tools/build285.sh
```

输出为 build/SanGuo-M2.8.5.exe 及根目录的 Windows ZIP。脚本在导出前运行回归测试。单独运行测试可执行 godot --headless -- --test，演示可执行 godot -- --demo。Preview 预设只用于渲染验证。发布包为 Windows x64，包含 Godot、字体和第三方许可信息。

## 工程结构

- game/province.gd 负责独立收支和运输，game/regent.gd 负责势力决策和攻守。
- game/campaign.gd 管理时间、寻路、城市、武将、遭遇及独立存档。
- game/main.gd 与 game/hud.gd 管理输入、镜头、界面与回放。
- game/valley.gd、life.gd、mount.gd 和着色器负责地形、实例化建筑、环境及骨骼动画。
- data/world.json 为共用区域地图。data/campaign.json 为剧本兵力、武将、设施和经济配置。调整地貌后以 Python 3、NumPy、SciPy 和 Pillow 运行 python tools/terrain.py 重建高度与底图。目前曲线河道及地形尺寸针对长江区域。增加新字时，使用 FontTools 执行 python tools/font.py /path/to/NotoSerifCJK-Regular.ttc，重新生成简体中文字体子集。
- 早期的 src/、data/scenario.json 和 tools/build.py 保留给 M2.1 回溯，不参与当前游戏构建。M2.8.5 使用独立存档。

## 素材与许可

art/faces.png 为原项目武将肖像，art/text.otf 是 Noto Serif CJK SC 的字形子集，见 art/OFL.txt。Godot 引擎及依赖许可见 art/Godot-LICENSE.txt 和 art/Godot-COPYRIGHT.txt。
