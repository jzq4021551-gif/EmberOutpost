# 余烬防线资产来源

## 本项目原创内容

街道、标志、建筑、车辆、武器、双手、感染者与标题角色均由项目中的 GDScript 构造。动作在运行时按关节和武器状态计算。天气、枪火、射击痕迹、界面图标与标识使用项目内几何、着色器或矢量路径。声音与配乐由 `tools/sound_design.py` 用振荡器、噪声、滤波器及延迟合成。没有引入第三方游戏模型、照片、录音或曲目。实机录像来自本项目自身运行。

补给箱、撤离门、信标和发光地标由 `game/survival/field.gd` 生成。实验室、设施展示、感染者变体和枪口模型由本项目的场景与角色脚本构造。搜索、治疗、呼叫、倒计时、整理物品和两种消声射击音效由 `tools/survival_audio.py` 合成。

实验室的循环通风声与首领重击声由 `tools/atmosphere.py` 合成，使用固定随机种子和数学生成的波形。

## 随包组件

- [Godot Engine 4.8 stable](https://godotengine.org/download/archive/4.8-stable/) 采用 MIT 许可。引擎声明见 [Godot-LICENSE.txt](Godot-LICENSE.txt)，相关依赖的声明见 [Godot-COPYRIGHT.txt](Godot-COPYRIGHT.txt)。对应源文件取自 [Godot 4.8-stable](https://github.com/godotengine/godot/tree/4.8-stable)。另见 [Godot 许可说明](https://godotengine.org/license/)。
- 中文界面使用 [Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc) 可变字体的字形子集 `OutpostSC.ttf`。原版权与 SIL Open Font License 1.1 见 [NotoSansSC-OFL.txt](NotoSansSC-OFL.txt)。使用 fontTools 子集化，保留字体元数据。源文件 SHA-256 为 `a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da`。
- 数字与拉丁标题使用 [Barlow Condensed Bold](https://github.com/google/fonts/tree/main/ofl/barlowcondensed) 的原始字库。原版权与 SIL Open Font License 1.1 见 [BarlowCondensed-OFL.txt](BarlowCondensed-OFL.txt)。字库 SHA-256 为 `e476562ec9c1e16cf16475895b511f08c804f438cc9a9f80a44ea50a0eeb5b65`。

上述许可分别适用于对应组件。游戏整体的发布许可由项目所有者另行决定。
