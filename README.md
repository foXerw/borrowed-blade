# 勇者，借一招！ · Borrowed Blade

**M8 试玩版 · 十二晨钟**　暮铃国的晨钟停了。勇者带着没有剑刃的「空铭」闯入钟庭。金光亮起的一瞬，闪过守卫的斧头，借来它的招式。现在回击，还是把这一招留给下一场的霜卫，决定权在你。

![晨钟冒险标题](docs/media/m8-title.png)

## 开始游戏

下载过本地 Windows 试玩包的玩家，解压后运行 `M8-Win64/BorrowedBlade-M8.exe`。程序为未签名 x64 测试构建。二进制包与预览录像保存在本地构建目录，仓库提供完整源码。

源码使用 [Godot 4.5.1 标准版](https://godotengine.org/download/archive/4.5.1-stable/)，导入 [game/project.godot](game/project.godot) 后按 F5，或在仓库根目录运行以下命令。

```powershell
godot --path game
```

第一次建议进 **晨钟冒险 → 新冒险 → 标准 → 稳路**。轻点 D 开战，进入攻击标线。看到金光按 K，借招后按 L 回身反击。三次 J 可以连斩，遇到亮甲的敌人用反击破甲。要练手可从标题进入四座演武场，练习交替、突斩和震波。光柱在冒险终战出现。

| 动作 | 键鼠默认 | 手柄默认 |
|---|---|---|
| 移动与跳跃 | A / D 或方向键，空格 | 左摇杆 / 十字键，A |
| 斩击、闪避、反击 | J、K 或 Shift、L | X、B、RB |
| 鼠标战斗 | 左键斩、右键闪、中键反击 | — |
| 暂停、确认、返回 | Esc、Enter、Esc | Start、A、B |
| 切换语言 | F2 | Back |
| 仅训练场切招与重置 | Tab、R | LB、Y |

标题设置支持换键和还原，战斗中的 F1 切换金光缓速、F3 切换统计与判定框、F4 调整震动、M 调整音量。林道中左键跟随、右键跳跃，Esc 回标题。完整说明见[中英试玩指南](docs/06_qa/play-m8.txt)。

## 一局冒险

- 六场守卫战在三个地区展开。选路时可看见对手和起手。稳路回血，险路多一个护符选项。血量与借来的招式跨房保留，招式只存一个，空挥也会消耗。
- 每两战可进一段林道。上路拾星，下路通行。按守灯约定的三个提示拾取或留下星星，空槽可获得预告招式，满槽改得分数。也可以直接前往下一战。
- 第七战迎战守钟者赫铎。紫色光柱锁定后可移动离开，也可金光闪避再反击。半血破冠后会连招。失败可以从首领入口反复重试。

![借光柱反击](docs/media/m6-return.png)

| 战技 | 操作与代价 |
|---|---|
| 标准 | 完整的方向闪避与三段连斩 |
| 追锋 | 闪避第 5–12 帧斩击，转身接第二刀。起刀失去无敌，打空不能接第三刀 |
| 静钟 | 松开方向键原地格挡，精准时立即反击。过早格挡会受伤。有方向时正常闪避 |

在战技选择页打开 **十二晨钟**，左右选目标，确认后选战技。每个目标在三种战技下分别记一枚印记。初始提供难度 0 和 1，打通当前最高档解锁下一档，最高 4。每日挑战以 UTC 日期生成种子。上次挑战可重选战技。图鉴和印记可在记录页查看。

![十二晨钟挑战](docs/media/m8-ring.png)

游戏只在本机保存进度。Windows 默认路径为 `%APPDATA%\Godot\app_userdata\Borrowed Blade`。每次房间切换保存，退出战斗后从该战入口继续。双代进度与键位可回退，恢复旧代可能丢失最后一次选择。请勿同时打开多个实例。

## 工程与测试

```text
game/
├── levels/           标题、冒险、林道、演武场、设置
├── actors/           勇者与守卫状态机、像素动画和首领
├── combat/           帧数据、三段连斩、闪避、招式和音效
├── run/              房间状态、护符、晨钟、存档和键位
├── art/              像素场景、武器、特效和有限粒子池
├── ui/               双语键表、原创字形、菜单与 HUD
└── tests/            逻辑、输入、全流程和导出检查
```

```powershell
# Windows PowerShell，换成自己的 Godot 4.5.1 控制台路径
.\tools\playtest.ps1 -Godot 'C:\Godot\Godot_v4.5.1-stable_win64_console.exe'
# 额外跑 36 局、损坏恢复压力测试和打包，需先安装同版本 Windows 导出模板
.\tools\playtest.ps1 -Godot 'C:\Godot\Godot_v4.5.1-stable_win64_console.exe' -Matrix -Export
# 单跑完整冒险或图形回放
godot --headless --path game --fixed-fps 60 --script res://tests/expedition.gd
godot --path game --fixed-fps 60 --script res://tests/marathon.gd -- --capture
```

[数值资源](game/combat/sparring.tres) · [遭遇规则](game/run/journey.gd) · [战技与挑战](game/run/bells.gd) · [本地化表](game/ui/words.gd) · [M8 验收记录](docs/06_qa/m8.md) · [立项目标](docs/00_product/brief.md)

本版以短局复玩为目标，包含一位双阶段首领，尚未制作大魔王终章。时长与反复游玩的吸引力待真人验证。角色、场景、字形和非音乐音效均由项目代码生成，未打包配乐。
