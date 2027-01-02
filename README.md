# 勇者，借一招！ · Borrowed Blade

**M20 试玩版 · 三盏归灯**　留一盏灯给通关的阿栗，再点一盏，从末灯村重新出发。

![三盏灯分别停在第三个清晨、回铃井和最后的交接](docs/media/m20-lamps.png)

标题选 **故事  天亮就还**。第一盏灯直接读取原有进度。上下选灯，左右选操作。选 **复制** 可以把当前进度带到另一盏空灯，之后分开游玩。灯位用满了，先把一份故事 **收起**，以后在空灯上点 **取回旧档**。

过了试桥，选 **手记** 读雀子的第一页。主线、支线和三个清晨共 34 页。左右翻页，上下换章，点击水面下方的书签也可以跳页。已有进度会直接点亮相应的书签。

![雀子透过小帆上的洞，认出三座避难台](docs/media/m20-note9.png)

**回声试炼**　从苇九手里借到的回剪，留到王闸再还。标题选 **回声试炼**，打过的章末对手都能单独再战。新玩家可以先找守卫热身。

![回声试炼中选择五战连打，左侧为守卫和五位章末对手](docs/media/m19-hall.png)

打赢故事里的王闸一战，选最右边的五盏灯，挑战 **五战连打**。每胜一场回血 25，手里没用完的招可以带到下一场。战败从赫铎重来。五档难度、三种战技各记最快时间和最少受伤次数。三盏灯里打败过的对手都可以挑战，成绩单独保存。

在故事里读快了，按 **↑** 回看上一句。听见出刀声就可以按下一刀。战败后选 **护灯重试**，两盏灯能各挡一次伤害，打完这场就熄灭。

从标题第一项 **故事  天亮就还** 开始，在末灯村拿到空铭，带着雀子的借据上山。已打通 M12 的玩家可选 **继续**，保留离村时的战技和持招。晨钟和烬潮仍可从标题独立游玩。

第一章有五段主线、七场战斗、三段林道和一口可回访的回铃井。跳上树冠迎战霜卫，在倒悬圣堂引开紫光，过廊桥时回头看一眼。打败赫铎后，亲手拉响晨钟，取海图登船。

已有 M13 登船存档，选择 **继续 → 进入第二章**。潮港、风峡、天堤可按任意顺序靠岸。每岸第二战可选单挑或双敌。把三件证物带回引航艇，在船墓辨认缆绳，去沉星殿向莎汀讨回那把刀。拖船斜台和第一章的回铃井都可以回访。

已有 M14 水阶存档，选 **继续 → 进入第三章**。过白苇滩，绕到车右侧推车上坡，在旧船舱找出当年递孩子的那双手。把三组门牌一一送回帐篷，给桑枝和自己摆好碗。剪水台上可以用普通斩击拆扣。湿绳棚可在章末补做，苇筏能送你回第二章。

已有 M15 封布存档，选 **继续 → 进入第四章**。在章首可改战技和难度，持招随身，护符重新选。看两台引水教具，在刻字间拼好剑刃，再下井挂回配重。落锤和手轮都能松销。见到桑枝的铜影后，记住序章铺门上的两道刻痕。

已有 M16 货笼存档，选 **继续 → 进入终章**。在厨房拆掉三束新线，去试闸廊看水流经谁家，再上十二级台阶找奥岑。漏掉的支线可以在试闸廊或最后交接前补做。通关后能回到选择前，用同一份存档看完三个清晨。

[M20 实机与验收](docs/06_qa/m20.md) · [M19 回声试炼](docs/06_qa/m19.md) · [M18 留一盏灯](docs/06_qa/m18.md) · [终章](docs/06_qa/m17.md) · [第四章](docs/06_qa/m16.md) · [第三章](docs/06_qa/m15.md) · [第二章](docs/06_qa/m14.md) · [第一章](docs/06_qa/m13.md) · [序章](docs/06_qa/m12.md) · [双语操作指南](docs/06_qa/play-m20.txt)

## M11 故事设计 · 天亮就还

[世界与人物](docs/01_story/world.md) · [主线分场稿（含结局）](docs/01_story/main-story.md) · [逐关设计](docs/02_levels/campaign.md) · [敌人与首领](docs/02_levels/encounters.md) · [制作计划与验收](docs/06_qa/m11.md)

用 PowerShell 7 运行 `pwsh -NoProfile -File ./tools/storybook.ps1` 即可生成离线手册 `build/BorrowedBlade-M11.html`，在路线预览中调整三岸顺序、选择支线并查看结局条件。

## 开始游戏

拿到 Windows 试玩包后，解压运行 `M20-Win64/BorrowedBlade-M20.exe`。程序为未签名 x64 测试构建。二进制包保存在本地构建目录，仓库提供完整源码。

源码使用 [Godot 4.5.1 标准版](https://godotengine.org/download/archive/4.5.1-stable/)，导入 [game/project.godot](game/project.godot) 后按 F5，或在仓库根目录运行以下命令。

```powershell
godot --path game
```

第一次建议从末灯村开始。按 Enter 翻页或与附近的目标互动，Esc 跳过当前对话。手柄 A 靠近目标时交互，离开后跳跃。村街上按住鼠标左键跟随光标，右键跳跃，在目标附近点击提示互动。战斗时看到金光按 K，借招后按 L 回身反击。三次 J 可以连斩。

| 动作 | 键鼠默认 | 手柄默认 |
|---|---|---|
| 移动与跳跃 | A / D 或方向键，空格 | 左摇杆 / 十字键，A |
| 斩击、闪避、反击 | J、K 或 Shift、L | X、B、RB |
| 鼠标战斗 | 左键斩、右键闪、中键反击 | — |
| 暂停、确认、返回 | Esc、Enter、Esc | Start、A、B |
| 试炼选择对手、难度、战技 | ↑ ↓ 选项，← → 调整，或点选 | 十字键或左摇杆 |
| 手记翻页、换章 | ← → 翻页，↑ ↓ 换章，或滚轮翻页 | 十字键或左摇杆 |
| 回看本段上一句 | ↑ 或点左下角 | 十字键上 |
| 切换语言 | F2 | Back |
| 仅训练场切招与重置 | Tab、R | LB、Y |

标题设置支持换键和还原，战斗中的 F1 切换金光缓速、F3 切换统计与判定框、F4 调整震动、M 调整音量。林道中左键跟随、右键跳跃，Esc 回标题。完整说明见[中英试玩指南](docs/06_qa/play-m20.txt)。

## 出刀和借招

前两刀响起时可以按下一刀，命中停顿会保留按键。脚下短条亮起时，闪避正在恢复。敌人攻击范围内的两个标记会向中间靠拢。见到金光再按闪避，有机会借到这一招。

![封桥岗的金光提示与体力条之间的两盏护灯](docs/media/m18-window.png)

「再试一次」保留原规则。「护灯重试」只影响本场剧情战，护灯会在护符之前挡下伤害，精准闪避窗口延长两帧，最长不超过闪避无敌时间。退出读档后恢复原规则。独立冒险和演武场没有护灯。

## 双敌接力

![潮港双敌接力，锚獒跃起，潮鸦候场](docs/media/m10-relay.png)

想直接练习可进 **演武场 → 双敌接力**，按 Tab 或手柄 LB 切换岛屿。

烬潮新局的第 2、4、6 场险路有两名敌人同时在场。潮港遇到潮鸦与锚獒，风峡遇到潮鸦与霜卫，天堤遇到锚獒与守卫。航路卡片显示先手、两人的血量和单次伤害。稳路仍是单挑。M9 在途存档沿用原遭遇。

右上金色名字指示当前出手者。两人轮流攻击，另一人会走位，也能被打中。可以闪过前排借招，或先集中火力击倒其中一人。一次攻击对每人最多命中一次，只有首次命中触发护符和区域蓄力。两人都倒下才结算一场，重试回到双敌登场前。

![蓄满的潮刃穿过两名敌人，第一击附加 9 点潮力](docs/media/m10-double.png)

## 烬潮远征

两篇都能从标题直接开始。烬潮和晨钟各有一份存档、五档难度、十二项目标与三种战技。两篇的按键、语言和声音设置共用。烬潮记录在远征大厅。战技页进入「十二潮令」选目标。

![航路](docs/media/m9-chart.png)

三处海岸各打两战，先选第一站，再从两个目的地里选下一站。每区首战会提供当地流派的护符，已集齐该系或选择无护符挑战时除外。场地蓄满后下一次命中追加 5 伤害，若用反击则追加 9，空挥保留。

| 地点 | 蓄力方法 | 护符流派 | 两件连携 | 四件再增加 |
|---|---|---|---|---|
| 潮港 | 在亮着的灯台站稳 | 回声 | 满槽精准闪避后命中反击可返招 | 空槽入场获震波，首次反击命中返招 |
| 风峡 | 追随移动风眼，跳起蓄得更快 | 连锋 | 第三刀命中重置闪避，短暂护身 | 第三刀命中时空槽获突斩 |
| 天堤 | 预告后光台亮起时踩上去 | 余火 | 受伤存活且空槽时获震波 | 受伤后命中反击可抵挡下次伤害 |

每局最多六件。试试四件连锋接两件回声，打完第三刀先留着突斩，等满槽精准闪避再用反击。也可选择「三火」，轮流凑出三组两件套。战斗中暂停，选护符，再按确认查看连携。

![护符选择](docs/media/m9-reward.png)

- 稳路回血，险路通常多一次换符和一个候选。每局初始两次换符，每份奖励限换一次。靠岸可补血、增加重试机会、补招或换符次数。
- 潮鸦的潮刃贴地扫过标记，起跳或迎着来刃移开可避。锚獒腾跃后砸向提前锁定的区域。两种攻击都能借，潮刃横穿战场，崩潮在对手脚下扩散。
- 第七战抵达沉星殿。风眼和光台轮流出现。焚帆王半血时换岸，留意上次砸地留下的潮印，下一击可能从那里反扫。

![潮港遭遇潮鸦](docs/media/m9-enemy3.png)

## 晨钟冒险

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

游戏只在本机保存进度。Windows 默认路径为 `%APPDATA%\Godot\app_userdata\Borrowed Blade`。故事按剧情节点保存，文件前缀为 story。晨钟用 chime，烬潮用 tide。未完成的战斗从该战入口继续。双代进度与键位可回退，恢复旧代可能丢失最后一次选择。请勿同时打开多个实例。

## 工程与测试

```text
game/
├── levels/           标题、末灯村、钟楼、三岸、白苇、铸坊、魔王城、冒险、林道、演武场、设置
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
# 额外跑两篇冒险共 72 局、15 轮五战连打、存档压力测试和打包，需先安装同版本 Windows 导出模板
.\tools\playtest.ps1 -Godot 'C:\Godot\Godot_v4.5.1-stable_win64_console.exe' -Matrix -Export
# 单跑完整冒险或图形回放
godot --path game --fixed-fps 60 --script res://tests/lastlight.gd -- --capture
godot --path game --fixed-fps 60 --script res://tests/belltower.gd -- --capture
godot --headless --path game --script res://tests/cindertide_story.gd
godot --path game --fixed-fps 60 --script res://tests/sails.gd -- --capture
godot --headless --path game --script res://tests/reed_cart.gd
godot --path game --fixed-fps 60 --script res://tests/river.gd -- --capture
godot --headless --path game --script res://tests/foundry_lesson.gd
godot --path game --fixed-fps 60 --script res://tests/foundry.gd -- --capture
godot --headless --path game --script res://tests/city_kitchen.gd
godot --headless --path game --script res://tests/mornings.gd
godot --path game --fixed-fps 60 --script res://tests/citadel.gd -- --capture
godot --headless --path game --fixed-fps 60 --script res://tests/citadel.gd -- --english --walk-only --lamps
godot --path game --fixed-fps 60 --script res://tests/lamps.gd -- --capture
godot --path game --fixed-fps 60 --script res://tests/trials.gd -- --capture
godot --path game --fixed-fps 60 --script res://tests/shelf.gd -- --capture
godot --headless --path game --fixed-fps 60 --script res://tests/trials.gd -- --matrix
# Windows 导出后，用 PowerShell 7.4 或更高版本解压、检查并运行包内程序
pwsh -NoProfile -File ./tools/check-package.ps1
godot --headless --path game --fixed-fps 60 --script res://tests/expedition.gd
godot --path game --fixed-fps 60 --script res://tests/relay.gd -- --capture
```

[数值资源](game/combat/sparring.tres) · [遭遇规则](game/run/journey.gd) · [战技与挑战](game/run/bells.gd) · [本地化表](game/ui/words.gd) · [M10 验收记录](docs/06_qa/m10.md) · [M9 验收记录](docs/06_qa/m9.md) · [立项目标](docs/00_product/brief.md)

M20 已开放主线 28 / 28 段、支线 3 / 3 段和三个可操作的尾声。从末灯村到魔王城可以一路玩到结局。另有两篇独立短局、演武场和回声试炼。时长与反复游玩的吸引力待真人验证。角色、场景、字形和非音乐音效均由项目代码生成，未打包配乐。
