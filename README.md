# 勇者，借一招！ · Borrowed Blade

一位不会魔法的见习勇者，要穿过永夜中的暮铃国，夺回失落的晨钟。

**M1 已可试玩 · 荧烬林道**  从第一块石台向右出发，跨过八个缺口，走到钟下。看到「晨钟已响」就到达终点了。当前版本用于调整移动手感，战斗、借招、音频与存档尚未加入。

![荧烬林道实机画面](docs/media/entry.png)

## 开始试玩

用 [Godot 4.5.1 标准版](https://godotengine.org/download/archive/4.5.1-stable/) 导入 [game/project.godot](game/project.godot)，按 F5。也可以在仓库根目录运行以下命令。命令中的 `godot` 代表本机 Godot 4.5.1 可执行文件。

```powershell
godot --path game
```

| 动作 | 键盘 | 手柄（Xbox 布局） |
|---|---|---|
| 左右移动 | A / D 或 ← / → | 左摇杆或十字键 |
| 跳跃 | 空格 | A |
| 回到起点 | R | Y |
| 中英文切换 | F2 | Back / View |
| 调试面板 | F3 | Start / Menu |

鼠标可以按住底栏的 A 或 D 移动，点击或按住跳跃，也可以点击重来、语言和调试。搭配键盘更方便同时移动和起跳。按住方向，在平台边缘前起跳，持续按住跳跃可越过更高的台阶。掉落后自动回到起点。语言设置仅在本次运行中有效。

![跃向下一块平台](docs/media/trail.png)

## 工程

```text
game/
├── project.godot           # 320×180，整数缩放，60 Hz 物理更新
├── actors/player/          # 角色场景、移动状态、数值资源、像素动画
├── levels/                 # 路线、碰撞、重置、相机
├── art/                    # 原创像素绘制、视差背景、落地与到达反馈
├── ui/                     # 输入提示、调试、双语文本和点阵字形
├── tests/                  # 冒烟、性能探针、引擎声明生成
└── export_presets.cfg      # Windows x86_64
docs/
├── 00_product/             # 立项与范围
├── 06_qa/                  # 测试过程、结果与待验收项
└── media/                  # Godot 运行截图
```

移动参数集中在 [default_movement.tres](game/actors/player/default_movement.tres)。重排平台时编辑 [cinderwood.gd](game/levels/cinderwood.gd) 中的 `LEDGES`，同时检查灯笼、树木和标牌的位置。所有游戏内文字由 [words.gd](game/ui/words.gd) 管理，新字符需要在 [pixel_type.gd](game/ui/pixel_type.gd) 补齐。

## 测试与导出

```powershell
godot --headless --path game --fixed-fps 60 --script res://tests/smoke.gd
godot --path game --script res://tests/perf.gd
```

安装同版本官方 Windows 导出模板后，在仓库根目录运行以下命令。将 EXE 与引擎声明一并保留。构建产物不会提交到 Git。

```powershell
New-Item -ItemType Directory -Force -Path build/windows
godot --headless --path game --export-release Windows ../build/windows/BorrowedBlade.exe
godot --headless --path game --script res://tests/notices.gd
```

[立项与里程碑](docs/00_product/brief.md) · [M1 验收记录](docs/06_qa/m1.md) · [终点画面](docs/media/arrival.png)
