# 勇者，借一招！ · Borrowed Blade

**M3 · 月下训练场**　看准守卫出手前的金光，闪过斧刃，借下这一招。可以立刻回身反击，也可以留到下一次交锋。

![精准闪避后空铭记录突斩](docs/media/m3-perfect.png)

## 试玩

Windows x64 试玩包解压后双击 `M3-Win64/BorrowedBlade-M3.exe`。本地构建目录与二进制包不纳入 Git。源码使用 [Godot 4.5.1 标准版](https://godotengine.org/download/archive/4.5.1-stable/)，导入 [game/project.godot](game/project.godot) 后按 F5。下文命令均在仓库根目录运行，`godot` 代表该版本的可执行文件。

```powershell
godot --path game
```

| 动作 | 键鼠 | 手柄（Xbox 布局） |
|---|---|---|
| 移动 | A / D 或 ← / → | 左摇杆或十字键 |
| 跳跃 | 空格 | A |
| 连斩 | J 或鼠标左键 | X |
| 闪避 | K、Shift 或鼠标右键 | B |
| 释放借招 | L、鼠标中键或点击招式槽 | RB |
| 切换训练招式并重来 | Tab | LB |
| 手动重置、清空胜场 | R | Y |
| 暂停与选项 | Esc | Start / Menu |
| 中英切换 | F2 | Back / View |

## 第一次反击

1. 轻点 D 开战，等守卫走近。留在地面的攻击标线内。
2. 头顶菱形亮起金光时按 K。成功时会短暂停顿，左上角显示刚借到的招式。按 F1 可关闭默认的金光缓速，练习原速判定。
3. 看到「借招成功」就按 L。闪避还没结束时也可以按，勇者会在穿身后转向守卫再出招。只存一招，再次精准闪避会保留原招。释放即消耗，未命中也会清空。

| 招式 | 守卫的预警 | 勇者反击 |
|---|---|---|
| 青色突斩 | 斜刃标志，单侧地面预警 | 向前追击，最多 32 点伤害 |
| 金色震波 | 波峰标志，两侧地面预警 | 从脚下向两侧扩散，最多 36 点伤害 |

![反击时的双向震波](docs/media/m3-quake.png)

按 Tab 可在交替、只练突斩和只练震波之间切换，切换时重新开局。普通三连斩仍能获胜，连点 J 三次，间隔约 0.2 秒。自动重开保留胜场，手动重来清零。储存的招式不跨回合。

**F3** 切换战斗统计和判定框，**F4** 循环屏幕震动强度，**M** 循环音效音量。暂停菜单支持方向键与回车、手柄十字键与 A、鼠标。为沿用旧设置，语言、声音、震动与缓速偏好继续保存在 `user://m2.cfg`。

## 工程与参数

```text
game/
├── project.godot               # 320×180，整数缩放，60 Hz 物理更新
├── actors/player/              # 移动、像素动画
├── actors/warden/              # 守卫状态机、武器与预警
├── combat/                     # 连击、精准闪避、招式资源、合成音效
├── levels/sparring.tscn        # M3 主场景，统一处理接触顺序
├── levels/cinderwood.tscn      # M1 林道，可在编辑器打开后按 F6
├── art/                        # 像素场景、刀光、借招特效与粒子
├── ui/                         # HUD、双语文本、原创字形
├── tests/                      # 回归、性能探针及第三方声明生成
└── export_presets.cfg          # Windows x86_64
```

- [战斗数值](game/combat/sparring.tres) · [移动数值](game/actors/player/default_movement.tres)
- [本地化表](game/ui/words.gd) · [原创点阵字形](game/ui/pixel_type.gd)
- [立项范围](docs/00_product/brief.md) · [M3 借招规格与 QA](docs/06_qa/m3.md) · [M2 战斗规格与 QA](docs/06_qa/m2.md) · [M1 林道验收](docs/06_qa/m1.md)

## 回归与导出

```powershell
godot --headless --path game --fixed-fps 60 --script res://tests/smoke.gd
godot --headless --path game --fixed-fps 60 --script res://tests/combat.gd
godot --headless --path game --fixed-fps 60 --script res://tests/borrow.gd
godot --path game --script res://tests/combat_perf.gd -- --borrow
```

安装同版本 Windows 导出模板后执行以下步骤。分发试玩包时请一并保留引擎声明。

```powershell
New-Item -ItemType Directory -Force -Path build/M3-Win64
godot --headless --path game --export-release Windows ../build/M3-Win64/BorrowedBlade-M3.exe
godot --headless --path game --script res://tests/notices.gd
Copy-Item docs/06_qa/play-m3.txt build/M3-Win64/README.txt
Compress-Archive -LiteralPath build/M3-Win64 -DestinationPath build/BorrowedBlade-M3-Win64.zip -Force
```

当前为单守卫的借招训练场，成长、正式关卡与 Boss 尚未接入。角色、场景、字形和非音乐音效均由项目代码生成。
