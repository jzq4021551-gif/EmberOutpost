# 余烬防线 · Ember Outpost

**v0.5.0　|　Windows x64　|　单人　|　简体中文**

[下载 Windows 版（约 40 MiB）](https://github.com/jzq4021551-gif/EmberOutpost/releases/download/v0.5.0/EmberOutpost-Win64.zip) · [版本说明与校验文件](https://github.com/jzq4021551-gif/EmberOutpost/releases/tag/v0.5.0) · [操作说明](docs/PLAY.txt)

在南桥路口搜集补给，返回避难所升级装备，再挑战地下实验室。标题页默认进入「南桥撤离」，第二项为「实验室突袭」。第三项「三波防守」保留第一阶段的 18 人战斗。

![南桥封锁线的生存模式实机画面](docs/media/salvage.png)

## 开始游戏

将 `EmberOutpost-Win64.zip` 完整解压，双击 **EmberOutpost.exe**，按 **Enter** 开始。工作区内可直接运行 `dist/EmberOutpost-Win64/EmberOutpost.exe`。请保留同目录的 `EmberOutpost.pck` 和 `licenses`。无需联网或安装引擎。显卡兼容性有问题时可用 `Compatibility.cmd` 以 1280 × 720 OpenGL 窗口启动。

| 动作 | 键鼠 |
| --- | --- |
| 移动、前进疾跑、跳跃、按住蹲伏 | W A S D、Shift、空格、Ctrl 或 C |
| 转向、开火、按住瞄准 | 移动鼠标、左键、右键 |
| 换弹、切换武器、直接选枪 | R、Q 或滚轮、1 手枪或 2 步枪 |
| 枪托近战、间歇提前开战 | V、F |
| 搜箱、呼叫撤离 | E |
| 医疗包、罐头 | H、G |
| 背包与地图、选择物资、使用、确认丢弃 | Tab、上下键或鼠标、Enter、连按两次 X |
| 暂停或继续、切换全屏、确认 | Esc、F11、Enter |

**生存撤离**　从左前方的黄色补给箱开始。每局有 8 箱，搜过 3 箱后就可以进北门青色区域按 E 呼叫，守满 10 秒自动撤离。离圈暂停倒计时。搜满后可继续寻找研究样本等高价值物资。持续开火会提前触发尸潮，90 秒后入夜。初始手枪和步枪分别带 14、30 发备用弹，弹匣全满。背包有 12 点负重，备用弹独立存放，超出上限的物品仍在原箱。医疗包和罐头分别恢复 45 和 20 点生命，共用 4 秒冷却。

**实验室突袭**　两翼的隔离舱和反应堆会挡住追兵，也会挡住射线。第二个补给箱会释放巨型变异体。搜满 3 箱并击杀首领才可撤离。横向离开首领重击的红色扇区。击中正在呼叫的嘶鸣者可以打断它。成功撤离额外获得 50 经验。两张地图各有 5 种随机支线，完成当局支线并撤离再得 40 经验。

![地下实验室首领战](docs/media/titan.png)

**三波防守**　看罗盘上的橙色菱形和准星旁的危险提示，感染者抬手时后退或按 V 打断。每波间有 6 秒换弹时间。换枪会取消正在进行的换弹。防守模式使用下列初始弹量。

| 武器 | 初始弹匣 + 备用 | 躯干伤害 | 特点 |
| --- | --- | --- | --- |
| K14 凛冬手枪 | 14 + 56 | 39 | 半自动，瞄准头部可一发击杀 |
| R30 赤隼步枪 | 30 + 120 | 28 | 全自动，短点射易控制，长连射扩大散布 |

中途失去焦点会暂停。可在“操作与设置”调整灵敏度、音量、镜头晃动、全屏和画面模式。默认“精细”，“流畅”模式降低阴影、后处理和抗锯齿开销，保留界面清晰度。偏好保存在 `%APPDATA%\EmberOutpost\preferences.cfg`。每次开局均恢复生命与弹药。

**避难所**　从标题或生存结算页进入。1 / 2 / 3 切换设施、枪械与技能，方向键选项目，回车支付升级，空格出发。可直接使用鼠标。第一次成功撤离建议用 2 件金属建仓库，花 1 个技能点学习生存训练。再次出发时会有 14 点负重和 110 点生命。

![避难所武器工作台](docs/media/shelter.png)

任意一把枪升到 1 级后，在「枪械强化」页选中它，按 R 或点击配件栏切换原装枪口、消声器和制退器。消声器将噪声及感染者听觉半径降至 30%，伤害降至 92%。制退器将后坐力降至 70%，噪声和听觉半径提高 20%。从避难所按 L 可直接进入实验室。

撤离时带回全部背包物资。死亡时扣除开局配给医疗包，剩下的物资按种类减半向下取整。撤离奖励 70 经验，搜箱每箱 10，击杀每名 3（上限 30 名）。每 100 经验获得 1 技能点。主动放弃没有奖励。结算与升级后自动保存到 `%APPDATA%\EmberOutpost\outpost.json`，备份扩展名为 `.bak`。未结束的对局不会保存。经典防守独立于避难所。

| 建设和训练 | 每一级的作用，最高两级 |
| --- | --- |
| 工作台、手枪与步枪 | 工作台解锁同级枪械强化，每把武器独立提升 10% 伤害 |
| 医疗站、仓库、研究室 | 分别增加 1 个初始医疗包、2 点负重、10 发步枪备用弹。研究室也解锁同级消音技术 |
| 战斗训练 | 后坐力和换弹时间各降低 10% |
| 生存训练 | 生命上限增加 10，医疗包多恢复 5 |
| 消音技术 | 枪声引发的噪声累积减少 20% |

## 文档与实机记录

- [第四、五阶段开发与实测](docs/实验室与体验优化.md) · [测试输出](docs/验证输出-v0.5.txt) · [地下实验室](docs/media/lab_opening.png) · [首领战](docs/media/titan.png) · [高危区结算](docs/media/lab_result.png)
- 使用下方的录制脚本可在本地生成 `docs/media/Survival.mp4`，观看南桥搜箱、尸潮、撤离、避难所升级和再次出发。录像约 41 秒，使用自动操作。

- [开箱](docs/media/cache.png) · [行动背包与地图](docs/media/pack.png) · [撤离](docs/media/evac.png) · [结算](docs/media/extracted.png)
- [第三阶段开发与实测](docs/生存与成长.md) · [设施升级](docs/media/store.png) · [技能](docs/media/skills.png) · [再次出发](docs/media/upgraded.png)
- 下方的战斗技术方案与实测记录保留第一阶段的版本信息。

- [技术方案](docs/技术方案.md) 涵盖环境、引擎选择、2.5D 实现、目录与架构、计划、资产及风险。
- [操作说明](docs/PLAY.txt) 与 Windows 包内说明一致。[测试记录](docs/测试记录.md) 含验收条件、修复与实测范围。
- [标题](docs/media/menu.png) · [开局](docs/media/opening.png) · [举枪](docs/media/aim.png) · [手枪](docs/media/handgun.png) · [命中](docs/media/hit.png) · [暂停](docs/media/paused.png) · [设置](docs/media/settings.png) · [胜利](docs/media/outcome.png) · [失守](docs/media/lost.png)
- 仓库保留实机截图。使用下方的录制脚本可在本地生成三波防守录像 `docs/media/EmberOutpost.mp4`。
- [素材与许可](licenses/ASSETS.md) 记录了原创建模与声音的生成方式，以及字体和引擎的授权。

## 从源码运行

工程入口为 [game/project.godot](game/project.godot)，推荐使用已验证的 Godot 4.8 stable 标准版。用 Godot 项目管理器导入该文件，初次导入完成后按 F5。地图、玩家和界面在运行时生成，编辑器主场景只放置入口节点。

也可在 Windows 上使用 PowerShell 7，从本目录依次执行下列命令。首次准备工具需要下载官方编辑器。只运行工程时可以省略 `-WithTemplates`，节省约 1.35 GB 的模板下载量。脚本校验文件哈希，将工具放在项目内的 `.local`。

```powershell
pwsh -NoProfile -File tools/Setup.ps1 -WithTemplates
& '.\.local\tools\Godot_v4.8-stable_win64_console.exe' --headless --path game --import
& '.\.local\tools\Godot_v4.8-stable_win64_console.exe' --path game
```

## 修改与复测

| 修改目标 | 入口 |
| --- | --- |
| 标题、暂停、设置、鼠标捕获 | [core/game.gd](game/core/game.gd)、[ui/menu.gd](game/ui/menu.gd) |
| 波次、胜负和音效事件 | [core/waves.gd](game/core/waves.gd)、[core/battle.gd](game/core/battle.gd) |
| 探索、尸潮、箱子和背包 | [expedition.gd](game/survival/expedition.gd)、[horde.gd](game/survival/horde.gd)、[field.gd](game/survival/field.gd)、[pack.gd](game/survival/pack.gd) |
| 生存指引与行动地图 | [survival_hud.gd](game/ui/survival_hud.gd)、[inventory.gd](game/ui/inventory.gd) |
| 存档、成长、避难所 | [profile.gd](game/progression/profile.gd)、[loadout.gd](game/progression/loadout.gd)、[shelter.gd](game/ui/shelter.gd)、[workshop.gd](game/progression/workshop.gd) |
| 实验室、变种外观、支线 | [lab.gd](game/world/lab.gd)、[mutant_art.gd](game/enemies/mutant_art.gd)、[assignment.gd](game/survival/assignment.gd) |
| 移动、视角、射击、换弹 | [combat/motor.gd](game/combat/motor.gd)、[combat/survivor.gd](game/combat/survivor.gd) |
| 枪械平衡 | [k14.tres](game/combat/k14.tres)、[r30.tres](game/combat/r30.tres) |
| 感染者、导航、地图掩体 | [infected.gd](game/enemies/infected.gd)、[street_grid.gd](game/world/street_grid.gd)、[block.gd](game/world/block.gd) |
| HUD、武器表现、声音 | [combat_hud.gd](game/ui/combat_hud.gd)、[viewmodel.gd](game/combat/viewmodel.gd)、[soundscape.gd](game/audio/soundscape.gd) |

```powershell
pwsh -NoProfile -File tools/Test.ps1 -Graphics
pwsh -NoProfile -File tools/Build.ps1 -Verify
pwsh -NoProfile -File tools/CheckPackage.ps1 -RealTime
pwsh -NoProfile -File tools/Source.ps1
```

`Test.ps1 -Quick` 覆盖基础战斗、流程、声音、生存和成长。完整回归还覆盖寻路、多次重开和不同帧率下的输入，`-Graphics` 增加渲染检查。导出、压缩和校验结果放在 `dist`。测试日志在 `.local/logs`，检查截图在 `.local/shots` 和 `%APPDATA%\EmberOutpost\verification`。使用 `EmberOutpost.exe -- --verify --survival` 自动验收生存模式。测试使用内存档，不影响玩家进度。

## 按需重建音频、字体和录像

已经包含运行所需的声音和字库。新增中文文本后，应重建字形子集再重新导入。可用 Python 3.14 运行以下命令，首次制备字库会取得并校验 Noto Sans SC。

```powershell
python -m pip install -r tools/requirements-dev.txt
python tools/fonts.py
python tools/sound_design.py
python tools/survival_audio.py
python tools/atmosphere.py
```

`pwsh -NoProfile -File tools/Record.ps1` 使用 Godot 的电影录制模式将固定场景的一局输出到 `.local/playthrough.avi`。若本机配有支持 libx264 的 FFmpeg，可在命令后加 `-FFmpeg ffmpeg.exe` 或指定完整路径，生成并解码检查 MP4。

加 `-Survival` 录制南桥撤离、基地升级和再次出发。实验室独立通关可通过 `EmberOutpost.exe -- --verify --lab` 检查。运行测试时不加载玩家档案。
