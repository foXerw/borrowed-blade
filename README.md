# 勇者，借一招！ · Borrowed Blade

**M2 · 月下训练场**　用横斩起手，上挑追击，最后以重劈击退守卫。也可以等他举斧，迎着攻击闪到背后，回身反击。

![第三刀命中守卫的游戏截图](docs/media/m2-cleave.png)

## 试玩

Windows x64 试玩包解压后双击 `M2-Win64/BorrowedBlade-M2.exe`。本地构建目录与二进制包不纳入 Git。源码使用 [Godot 4.5.1 标准版](https://godotengine.org/download/archive/4.5.1-stable/)，导入 [game/project.godot](game/project.godot) 后按 F5。下文命令均在仓库根目录运行，`godot` 代表该版本的可执行文件。

```powershell
godot --path game
```

| 动作 | 键鼠 | 手柄（Xbox 布局） |
|---|---|---|
| 移动 | A / D 或 ← / → | 左摇杆或十字键 |
| 跳跃 | 空格 | A |
| 连斩 | J 或鼠标左键 | X |
| 闪避 | K、Shift 或鼠标右键 | B |
| 手动重置、清空胜场 | R | Y |
| 暂停与选项 | Esc | Start / Menu |
| 中英切换 | F2 | Back / View |

首次移动、跳跃或出招后开始切磋。靠近后连点三次攻击，间隔约 0.2 秒。按住攻击键只出一刀。命中后可以闪避取消，挥空则要等刀锋划过。勇者血条下方的细条显示闪避冷却。倒下后自动开始下一轮，手动重来会清空胜场。

![守卫的蓄力预警](docs/media/m2-tell.png)

守卫举斧时注意脚下的橙色预警条。快填满时朝守卫闪避，穿到背后，松开方向出刀，近距离会自动转身。斧刃亮白后，普通命中无法打断出招。

**F3** 切换战斗统计和判定框，**F4** 循环屏幕震动强度，**M** 循环音效音量。暂停菜单支持方向键与回车、手柄十字键与 A、鼠标。语言、声音和震动偏好保存在 `user://m2.cfg`。

## 工程与参数

```text
game/
├── project.godot               # 320×180，整数缩放，60 Hz 物理更新
├── actors/player/              # 移动、像素动画
├── actors/warden/              # 守卫状态机、武器与预警
├── combat/                     # 连击、闪避、战斗数值、合成音效
├── levels/sparring.tscn        # M2 主场景，统一处理接触顺序
├── levels/cinderwood.tscn      # M1 林道，可在编辑器打开后按 F6
├── art/                        # 像素场景、刀光与粒子
├── ui/                         # HUD、双语文本、原创建字
├── tests/                      # 回归、性能探针及第三方声明生成
└── export_presets.cfg          # Windows x86_64
```

- [战斗数值](game/combat/sparring.tres) · [移动数值](game/actors/player/default_movement.tres)
- [本地化表](game/ui/words.gd) · [原创点阵字形](game/ui/pixel_type.gd)
- [立项范围](docs/00_product/brief.md) · [M2 战斗规格与 QA](docs/06_qa/m2.md) · [M1 林道验收](docs/06_qa/m1.md)

## 回归与导出

```powershell
godot --headless --path game --fixed-fps 60 --script res://tests/smoke.gd
godot --headless --path game --fixed-fps 60 --script res://tests/combat.gd
godot --path game --script res://tests/combat_perf.gd
```

安装同版本 Windows 导出模板后执行以下步骤。分发试玩包时请一并保留引擎声明。

```powershell
New-Item -ItemType Directory -Force -Path build/M2-Win64
godot --headless --path game --export-release Windows ../build/M2-Win64/BorrowedBlade-M2.exe
godot --headless --path game --script res://tests/notices.gd
Copy-Item docs/06_qa/play-m2.txt build/M2-Win64/README.txt
Compress-Archive -LiteralPath build/M2-Win64 -DestinationPath build/BorrowedBlade-M2-Win64.zip -Force
```

当前为近战原型，借招、成长与 Boss 尚未接入。角色、场景、字形和非音乐音效均由项目代码生成。
