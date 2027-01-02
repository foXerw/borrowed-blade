extends RefCounted
## Text keys shared by HUD, controls and the debug overlay.
const STRINGS := {
	"STORY":["故事  天亮就还","STORY  BACK BY DAWN"],
	"TIDE":["烬潮远征","CINDERTIDE"], "TIDE_BELLS":["十二潮令","TIDE ORDERS"],
	"TIDE_TITLE":["挑战焚帆王","CINDERTIDE   THE ADMIRAL"],
	"TIDE_WON":["焚帆王已败","ADMIRAL DEFEATED"], "TIDE_STAMP":["潮令达成  获得印记","ORDER COMPLETE   SEAL EARNED"],
	"TIDE_BOSS":["焚帆王  可重来","ADMIRAL   FREE RETRIES"],
	"ENEMY_3":["潮鸦","TIDE ROOK"], "ENEMY_4":["锚獒","ANCHOR HOUND"], "ENEMY_5":["焚帆王","CINDER ADMIRAL"],
	"SKIM":["潮刃","SKIM"], "CRASH":["崩潮","CRASH"], "TIDE_PHASE":["回潮","RIPTIDE"],
	"TIDE_HINT3":["跳过潮刃  金光时闪避借招","JUMP THE BLADE OR DODGE ON GOLD"],
	"TIDE_HINT4":["离开落点  金光时闪避借招","LEAVE THE MARK OR DODGE ON GOLD"],
	"TIDE_HINT5":["半血换岸  小心回潮反扫","SWAPS SIDES AT HALF HP   WATCH THE RETURN"],
	"RELAY":["双敌接力","TAG DUEL"], "RELAY_RISK":["险路  双敌","ELITE PAIR"],
	"RELAY_HINT":["双敌交替出招  反击可同时命中","THEY TAKE TURNS   ONE CAST CAN HIT BOTH"],
	"DOUBLE_HIT":["一招双中","DOUBLE HIT"],
	"PAIR_HP":["血 %d+%d  伤害 %d","HP %d+%d  DMG %d"],
	"PAIR_0":["守卫","WARDEN"], "PAIR_1":["霜卫","FROST"],
	"PAIR_3":["潮鸦","ROOK"], "PAIR_4":["锚獒","HOUND"],
	"ISLE0":["潮港","TIDE PORT"], "ISLE1":["风峡","WIND GAP"], "ISLE2":["天堤","SKY DAM"], "ISLE3":["沉星殿","STARFALL"],
	"FIELD0":["灯台上站定蓄力","STAND STILL ON THE LIT DOCK"],
	"FIELD1":["追风眼蓄力  跳跃加速","FOLLOW THE WIND   JUMP TO CHARGE FASTER"],
	"FIELD2":["光台亮起时站上蓄力","STEP ON THE PLATE WHEN IT FLASHES"],
	"FIELD3":["风眼与光台交替","WIND AND LIGHT TAKE TURNS"],
	"FIELD_POWER":["蓄满后下次命中+5  反击+9","FULL CHARGE   NEXT HIT +5 OR CAST +9"],
	"FIELD_FULL":["蓄满","READY"], "FIELD_HIT":["潮力","SURGE"],
	"CHART":["选择航路","CHART A COURSE"], "CHART_PERK":["首战必出%s护符","FIRST REWARD OFFERS %s"],
	"CHART_SOLO":["孤刃  禁用护符","LONE EDGE   NO CHARMS"],
	"CHART_HOST":["区域 %d / 3","ISLE %d / 3"], "CHART_FINAL":["前往沉星殿","TO STARFALL"],
	"DOCK":["靠岸补给","MAKE PORT"], "DOCK_HP":["回血32","HEAL 32"], "DOCK_PLUS":["重来+1","RETRY +1"],
	"DOCK_SWAP":["换符+2","REROLLS +2"], "DOCK_HOLD":["保留借招","KEEP MOVE"], "DOCK_MOVE":["获得%s","GAIN %s"],
	"DOCK_NEXT":["下场  %s","NEXT   %s"], "DOCK_BOSS":["终战血最少%d  可重来","FINAL   MIN %d HP   FREE RETRIES"],
	"ROLL":["换一组  剩余%d次","REROLL   %d LEFT"], "ROLL_LEFT":["换符 %d","ROLLS %d"],
	"FAM0":["回声","ECHO"], "FAM1":["连锋","EDGE"], "FAM2":["余火","EMBER"],
	"WEAVE":["护符连携","CHARM SETS"], "WEAVE_RULE":["同系2件和4件激活","EQUIP 2 AND 4 OF A KIND"],
	"SET02":["满槽精准后反击命中返招","PERFECT WITH FULL SLOT   REFUND ON HIT"],
	"SET04":["开战空槽得震波  首次反击命中返招","EMPTY GETS QUAKE   FIRST CAST HIT REFUNDS"],
	"SET12":["第三刀命中重置闪避并护身","FINISHER RESETS DASH AND GRANTS GUARD"],
	"SET14":["第三刀命中空槽得突斩","FINISHER GRANTS RUSH IF EMPTY"],
	"SET22":["受伤空槽得震波","TAKE A HIT WITH EMPTY SLOT TO GET QUAKE"],
	"SET24":["受伤后反击命中可挡下次受伤","AFTER DAMAGE   LAND A CAST TO BLOCK A HIT"],
	"PRIME0":["返招","REFUND"], "PRIME1":["护身","GUARD"], "PRIME2":["抵挡","SHIELD"],
	"REVENGE":["反击得盾","CAST TO SHIELD"],
	"TQ0":["战胜焚帆王","DEFEAT THE ADMIRAL"],
	"TT5":["专精","MASTERY"], "TQ5":["同系4件护符通关","WIN WITH A FOUR PIECE SET"],
	"TM5":["同系2件和4件激活","TWO AND FOUR PIECES UNLOCK POWERS"],
	"TT6":["三火","TRIAD"], "TQ6":["三系各2件护符通关","WIN WITH ALL THREE PAIRS"],
	"TM6":["每区首战必出对应护符","EACH ISLE OFFERS ITS OWN SET FIRST"],
	"TIDE_LOG":["烬潮记录","TIDE RECORDS"], "CHIME_LOG":["晨钟记录","BELL RECORDS"],
	"TIDE_SCORE":["分数 %d   潮力 %d","SCORE %d   SURGES %d"], "PICK_BONUS":["胜利换符+1  护符3选1","REROLL +1   CHOOSE ONE OF THREE"],
	"TIDE_ELITE":["强敌  换符+1  护符3选1","ELITE   REROLL +1   PICK ONE OF THREE"],
	"TIDE_GO":["前往%s","SAIL TO %s"], "TO_SETS":["查看连携","VIEW SETS"],
	"TIDE_ARCHIVE":["记录","LOG"], "TIDE_PACT":["第%d令","ORDER %d"],
	"BELLS":["十二晨钟","TWELVE BELLS"], "OATH":["选择战技","CHOOSE TECHNIQUE"],
	"O0":["标准","CLASSIC"], "O1":["追锋","GALE"], "O2":["静钟","STILL BELL"],
	"OD0":["自由闪避  三连斩","DASH AND CHAIN THREE CUTS"],
	"OD1":["闪避中斩击  回身追斩","SLASH MID DASH FOR CUT TWO"],
	"OD2":["无方向闪避  原地借招","DASH IN PLACE TO PARRY"],
	"OH0":["金光时闪避借招  反击破甲","DASH ON GOLD TO BORROW   CAST BREAKS ARMOR"],
	"OH1":["起刀失去无敌  挥空不能连斩","LOSE GUARD   A MISS ENDS THE CHAIN"],
	"OH2":["精准立刻可反击  早按受伤","IMMEDIATE CAST   EARLY TAKES DAMAGE"],
	"QUEST":["守灯约定","BEACON PACT"], "TAKE_MOVE":["获得%s","GAIN %s"],
	"BELLS_DONE":["印记 %d / 36","SEALS %d / 36"],
	"TARGET":["目标 %d / %d","GOAL %d / %d"],
	"STAMP":["晨钟已响  获得印记","BELL RESTORED   SEAL EARNED"],
	"SEAL_MISS":["胜利  未完成目标","VICTORY   GOAL MISSED"],
	"NO_BELLS":["未完成","NOT CLEARED"], "BELL_NO":["第%d钟","BELL %d"],
	"TIER4":["难度4开启","REQUIRES TIER 4"],
	"T0":["初光","FIRST LIGHT"], "Q0":["战胜赫铎","DEFEAT HEDOR"],
	"M0":["精准闪避  借招反击","DODGE ON GOLD TO STEAL A MOVE"],
	"T1":["断钢","STEEL"], "Q1":["第三刀命中8次  通关","LAND 8 FINISHERS AND WIN"],
	"M1":["第三刀+8  反击-10","FINISHER +8   CAST -10"],
	"T2":["回声","ECHO"], "Q2":["反击命中10次  通关","LAND 10 COUNTERS AND WIN"],
	"M2":["反击+8  每刀-3","CAST +8   SLASH -3"],
	"T3":["听风","WIND"], "Q3":["精准闪避12次  通关","12 PERFECT DODGES AND WIN"],
	"M3":["精准窗口+2帧  敌出手加速","WINDOW +2F   FASTER FOES"],
	"T4":["铁冠","IRON CROWN"], "Q4":["6场险路  通关","WIN ALL 6 ELITE FIGHTS AND CLEAR"],
	"M4":["全程险路  胜利回血4","ELITES ONLY   HEAL 4 AFTER EACH"],
	"T5":["拾星","STARFALL"], "Q5":["拾取9颗星  通关","COLLECT 9 STARS AND WIN"],
	"M5":["上路拾星  每星回血6","HIGH ROUTE   HEAL 6 PER STAR"],
	"T6":["守灯","KEEPER"], "Q6":["完成3次守灯约定  通关","COMPLETE ALL 3 BEACON PACTS AND WIN"],
	"M6":["按指定路线拾星  获得借招","MATCH THE STAR PATTERN FOR A MOVE"],
	"T7":["孤刃","LONE EDGE"], "Q7":["无护符通关","WIN WITH NO CHARMS"],
	"M7":["胜利可选择借招或回血","WIN TO CHOOSE A MOVE OR HEAL"],
	"T8":["血月","ECLIPSE"], "Q8":["血量上限50  通关","WIN WITH ONLY 50 MAX HP"],
	"M8":["每刀伤害+4","SLASH DAMAGE +4"],
	"T9":["归来","HOMECOMING"], "Q9":["不重来通关","WIN WITHOUT RETRYING"],
	"M9":["无招时自动获得敌人起手招","EMPTY SLOT GAINS THE OPENING MOVE"],
	"T10":["无瑕","FLAWLESS"], "Q10":["至少5场无伤  通关","WIN 5 FIGHTS UNHURT AND CLEAR"],
	"M10":["敌人血量下降  伤害+6","FOES HAVE LESS HP AND DEAL +6"],
	"T11":["终曲","FINALE"], "Q11":["难度4  至少3场险路  通关","TIER 4   WIN 3 ELITE FIGHTS AND CLEAR"],
	"M11":["敌人连招加速","FASTER ENEMY CHAINS"],
	"HOLD":["保留借招","KEEP MOVE"], "GAIN_MOVE":["获得借招","TAKE MOVE"],
	"SAFE_RUN":["胜利回血4  护符3选1","HEAL 4   PICK 1 OF 3"],
	"SOLO_RUN":["胜利后补给或借招","WIN TO HEAL OR TAKE A MOVE"],
	"TRAIL_LIMIT":["回血8  每星+6  血上限50","HEAL 8 + 6 PER STAR   MAX 50 HP"],
	"BAD_SAVE": ["存档已损坏", "DAMAGED SAVE"],
	"RESCUE": ["保留旧档并新建存档", "COPY DAMAGED FILES AND START FRESH"],
	"ERASE": ["新建存档", "NEW SAVE"],
	"READ_ONLY": ["存档不可用", "SAVE UNAVAILABLE"],
	"NO_WRITE": ["本场无法保存", "THIS RUN WILL NOT SAVE"],
	"KB_SPACE": ["SP","SP"],
	"PATH_TAKE": ["拾","TAKE"], "PATH_LEAVE": ["留","LEAVE"],
	"PATH_MATCH": ["守灯成功","PATTERN MATCHED"], "PATH_SCORE": ["+55","+55"],
	"CONTROLS":["设置","SETTINGS"], "KEYS":["按键","CONTROLS"], "KEYBOARD":["键盘","KEYS"],
	"MOUSE":["鼠标","MOUSE"], "GAMEPAD":["手柄","PAD"], "GO_LEFT":["左移","LEFT"], "GO_RIGHT":["右移","RIGHT"],
	"RESET_KEYS":["恢复默认","RESET KEYS"], "PREFS":["选项","OPTIONS"],
	"BIND_NAV":["方向选择  确认改键  ESC返回","ARROWS CHOOSE  ENTER CHANGE  ESC BACK"],
	"BIND_PAD":["方向选择  A确认  B返回","DPAD CHOOSE   A CHANGE   B BACK"],
	"BIND_WAIT":["按新键  ESC取消","PRESS INPUT   ESC CANCEL"],
	"BIND_WAIT_PAD":["按新键  START取消","PRESS BUTTON   START CANCEL"],
	"BIND_CONFLICT":["已交换按键","BINDINGS SWAPPED"], "BIND_FIXED":["保留键  请换键","RESERVED   TRY ANOTHER"],
	"BIND_SAVED":["已保存","SAVED"], "BIND_DEFAULT":["确认恢复默认按键","RESET ALL KEYS"],
	"PAD_LOST":["手柄断开","PAD DISCONNECTED"], "BIND_DENIED":["请按所选设备的键","USE SELECTED DEVICE"],
	"PREF_NAV":["左右更改  确认返回","LEFT RIGHT ADJUST   BACK TO RETURN"], "LANGUAGE":["语言","LANGUAGE"],
	"PILLAR": ["光柱", "PILLAR"], "CROWN": ["破冠", "CROWN BREAK"],
	"BOSS_NAME": ["守钟者  赫铎", "KEEPER HEDOR"],
	"BOSS_HINT": ["紫光锁定后移动  金光可借", "LEAVE THE MARK OR DASH ON GOLD TO BORROW"],
	"NO_SAVE": ["未存档", "UNSAVED"], "DAY": ["今日", "DAILY"],
	"NO_HISTORY": ["新冒险", "NO RUNS YET"],
	"STARTER": ["移动开战   %s 连斩   金光时按 %s", "MOVE    %s SLASH    GOLD FLASH %s"],
	"PIECES": ["护符 %d", "CHARMS %d"],
	"HELP_RUN": ["重来 %d    星 %d", "RETRY %d   STARS %d"],
	"HP_DESC": ["血 %d   伤害 %d", "HP %d   DMG %d"],
	"CONTRACT": ["本场", "RULE"],
	"EXPLORE": ["晨钟冒险", "EXPEDITION"], "RECORDS": ["记录", "RECORDS"],
	"PATH_TIP": ["上路拾星  下路通关", "HIGH FOR STARS   LOW TO EXIT"],
	"PATH_RETURN": ["返回灯台", "TO BEACON"],
	"RUN_TITLE": ["挑战守钟者", "THE BELL KEEPER"],
	"RUN_NEW": ["新冒险", "NEW RUN"], "RUN_DAILY": ["今日挑战", "DAILY RUN"],
	"RUN_LAST": ["上次挑战", "REPLAY SEED"], "LEVEL": ["难度  %d", "TIER  %d"],
	"OVERWRITE": ["放弃上次冒险", "REPLACE ACTIVE RUN"],
	"REPLACE": ["确认放弃", "ABANDON RUN"],
	"RUN_STATS": ["%d 场   %d 胜   最佳 %d", "%d RUNS   %d WINS   BEST %d"],
	"RUN_HP": ["血 %d", "HP %d"], "RUN_FOES": ["%d / 7", "%d / 7"],
	"SAVE_FAILED": ["存档失败", "SAVE FAILED"], "RESTORED": ["存档已恢复", "SAVE RESTORED"],
	"ROUTE": ["选择路线", "CHOOSE A ROUTE"], "CALM": ["稳路", "SAFE"], "RISK": ["险路", "ELITE"],
	"ENEMY_0": ["守卫", "WARDEN"], "ENEMY_1": ["霜卫", "FROST"], "ENEMY_2": ["赫铎", "HEDOR"],
	"OPEN": ["起手  %s", "OPENS  %s"],
	"SAFE_PAY": ["胜利回血10  护符2选1", "WIN +10 HP   PICK 1 OF 2"],
	"HARD_PAY": ["强敌  护符3选1  分数+100", "ELITE   PICK 1 OF 3   +100 PTS"],
	"BOSS_PAY": ["守钟者  可重来", "KEEPER   FREE RETRIES"],
	"STOW": ["保留借招到下场", "BRING A BORROWED MOVE TO THE NEXT FIGHT"],
	"ARMOR": ["亮甲时反击可破甲", "CAST TO BREAK GLOWING ARMOR"],
	"REWARD": ["选择护符", "PICK A CHARM"], "HEAL": ["补给", "REST"],
	"HEAL_DESC": ["放弃护符  回血28", "SKIP CHARM   HEAL 28 HP"],
	"CROSS": ["晨钟林道", "THE BELL ROAD"], "PATH_GO": ["拾星", "TAKE TRAIL"],
	"SKIP": ["直接开战", "SKIP TO BATTLE"],
	"PATH_HELP": ["回血8  每星+6  满星重来+1", "HEAL 8 + 6 PER STAR   3 STARS +1 RETRY"],
	"PATH_FINAL": ["回血8  每星+6  血最少60", "HEAL 8 + 6 PER STAR   MIN 60 HP"],
	"FALLEN": ["战败", "FALLEN"], "LIVES": ["重来  %d 次", "%d RETRIES"],
	"AGAIN": ["再战", "FIGHT AGAIN"], "END_RUN": ["结束冒险", "END RUN"],
	"FINISH": ["晨钟已响", "DAWNBELL RESTORED"], "GAIN": ["新难度  %d", "TIER %d UNLOCKED"],
	"SCORE_RUN": ["分数 %d    星 %d", "SCORE %d    STARS %d"],
	"STAT": ["精准 %d    反击 %d    险路 %d", "PERFECT %d   CASTS %d   ELITES %d"],
	"SEED": ["#%d", "#%d"], "ARCHIVE": ["护符  %d / 12", "CHARMS  %d / 12"],
	"UNKNOWN": ["未获得", "UNDISCOVERED"], "BUILD": ["护符", "CHARMS"],
	"NO_RELICS": ["未获得护符", "NO CHARMS YET"],
	"RECENT": ["上次冒险", "RECENT RUNS"], "BOOK": ["护符记录", "CHARM BOOK"],
	"CHOICE": ["上下选择  确认", "UP DOWN   ENTER TO PICK"], "LEAVE": ["回主页", "TITLE"],
	"FLOW": ["金光时闪避借招  反击破甲", "DASH ON GOLD TO BORROW   CAST TO BREAK ARMOR"],
	"PREV": ["上页", "PREV"], "NEXT": ["下页", "NEXT"],
	"DAMAGE_UP": ["伤害+%d", "DMG +%d"], "HP_GAIN": ["回血%d", "HEAL %d"],
	"BREAK": ["破甲", "ARMOR BREAK"], "READY": ["反击", "READY"],
	"PULSE": ["反击+8  第三刀-4", "CAST +8   FINISHER -4"],
	"HUNGER": ["第三刀回血2  受伤+3", "FINISHER HEALS 2   TAKE +3 DMG"],
	"STORM": ["闪避冷却-8帧  敌出手加速", "DASH COOLDOWN -8F   FASTER FOES"],
	"SILENCE": ["持招时每刀+3  反击-6", "HOLD MOVE FOR +3 SLASH   CAST -6"],
	"R0": ["破印", "UNSEAL"], "D0": ["反击伤害+6", "CAST DAMAGE +6"],
	"R1": ["听风", "LISTEN"], "D1": ["精准闪避窗口+2帧", "PERFECT WINDOW +2 FRAMES"],
	"R2": ["重鸣", "RING"], "D2": ["满槽精准后反击+16", "FULL SLOT PERFECT   CAST +16"],
	"R3": ["汲焰", "SIPHON"], "D3": ["首次反击命中回血10", "FIRST CAST HIT HEALS 10"],
	"R4": ["断钢", "SUNDER"], "D4": ["第三刀伤害+5", "FINISHER DAMAGE +5"],
	"R5": ["藏锋", "RESERVE"], "D5": ["持招时每刀伤害+2", "HOLD MOVE   SLASH +2"],
	"R6": ["追光", "CHASE"], "D6": ["反击命中后下一刀+10", "CAST HIT   NEXT SLASH +10"],
	"R7": ["背水", "DEFIANCE"], "D7": ["血40及以下伤害+5", "AT 40 HP OR LESS   DAMAGE +5"],
	"R8": ["轻羽", "FEATHER"], "D8": ["闪避冷却-6帧", "DASH COOLDOWN -6 FRAMES"],
	"R9": ["归刃", "RETURN"], "D9": ["第三刀首次命中回血6", "FIRST FINISHER HEALS 6"],
	"R10": ["替命", "DECOY"], "D10": ["每战一次耗招抵挡致命伤", "USE MOVE TO LIVE ONCE A FIGHT"],
	"R11": ["余温", "EMBER"], "D11": ["胜利回血5", "HEAL 5 AFTER VICTORY"],
	"TITLE": ["勇者，借一招！", "BORROWED BLADE"],
	"SUBTITLE": ["BORROWED BLADE", "勇者，借一招！"],
	"HOME": ["回主页", "TITLE"],
	"PRACTICE": ["演武场", "TRAINING"],
	"EXIT": ["退出", "QUIT"],
	"CONFIRM": ["确认", "OK"], "BACK": ["返回", "BACK"],
	"ARENA_0": ["月林钟庭", "MOON COURT"], "ARENA_1": ["熔炉", "FOUNDRY"],
	"ARENA_2": ["倒悬圣堂", "INVERTED CHAPEL"], "ARENA_3": ["血月王座", "BLOOD THRONE"],
	"KB_ACCEPT": ["ENTER", "ENTER"], "PAD_ACCEPT": ["A", "A"],
	"COUNTER": ["反击", "CAST"], "SLOT": ["借招", "BORROW"],
	"KB_COUNTER": ["L", "L"], "PAD_COUNTER": ["RB", "RB"],
	"KB_DRILL": ["TAB", "TAB"], "PAD_DRILL": ["LB", "LB"],
	"TEACH": ["移动开战   金光时按 %s", "MOVE TO START   GOLD FLASH   %s"],
	"NOW": ["按 %s 闪避", "%s  DODGE"],
	"RUSH": ["突斩", "RUSH"], "QUAKE": ["震波", "QUAKE"],
	"ASSIST": ["缓速", "SLOW CUE"], "DRILL": ["换招", "DRILL"],
	"ALTERNATE": ["交替", "MIX"],
	"KEPT": ["保留原招", "MOVE KEPT"], "NO_MOVE": ["先借招", "DODGE ON GOLD"],
	"EARLY": ["闪避过早", "EARLY DODGE"], "PERFECT": ["借招成功  %s 反击", "PERFECT  %s CAST"],
	"CASTING": ["%s", "%s"], "COUNTER_HIT": ["反击命中", "COUNTER"],
	"TIMING_M3": ["G %d  P %d  C %d", "G %d  P %d  C %d"],
	"HERO": ["勇者", "HERO"], "FOE": ["守卫", "WARDEN"],
	"CUT": ["连斩", "SLASH"], "DASH": ["闪避", "DASH"],
	"MENU": ["暂停", "MENU"], "RESUME": ["继续", "RESUME"],
	"SHAKE": ["震动", "SHAKE"], "SOUND": ["声音", "SOUND"],
	"OFF": ["关", "OFF"], "ON": ["开", "ON"],
	"WIN": ["获胜", "VICTORY"], "LOSE": ["战败", "DEFEAT"],
	"CHAIN": ["%d 连击", "%d HITS"], "SCORE": ["%d 胜", "%d WINS"],
	"HP": ["%d", "%d"], "DAMAGE": ["DMG %d  DPS %d", "DMG %d  DPS %d"],
	"TIMING": ["F %d  HIT %d  CD %d", "F %d  HIT %d  CD %d"],
	"TECH": ["FPS %d  IF %d  STOP %d", "FPS %d  IF %d  STOP %d"],
	"KB_CUT": ["J", "J"], "KB_DASH": ["K", "K"], "KB_MENU": ["ESC", "ESC"],
	"PAD_CUT": ["X", "X"], "PAD_DASH": ["B", "B"], "PAD_MENU": ["START", "START"],
	"STAGE": ["荧烬林道", "CINDERWOOD"],
	"GOAL": ["晨钟已响", "BELL REACHED"],
	"MOVE": ["移动", "MOVE"],
	"JUMP": ["跳跃", "JUMP"],
	"RETRY": ["重来", "RETRY"],
	"LANG": ["EN", "中"],
	"DEBUG": ["调试", "DEBUG"],
	"IDLE": ["停", "IDLE"],
	"RUN": ["跑", "RUN"],
	"RISE": ["升", "RISE"],
	"FALL": ["落", "FALL"],
	"LAND": ["地", "LAND"],
	"PERF": ["FPS %d   X %d   Y %d", "FPS %d   X %d   Y %d"],
	"SPEED": ["VX %d   VY %d   #%d", "VX %d   VY %d   #%d"],
	"TICKS": ["C %d   B %d   %s", "C %d   B %d   %s"],
	"KB_MOVE": ["A D", "A D"], "KB_JUMP": ["SPACE", "SPACE"],
	"KB_RETRY": ["R", "R"], "KB_LANG": ["F2", "F2"], "KB_DEBUG": ["F3", "F3"],
	"PAD_MOVE": ["L", "L"], "PAD_JUMP": ["A", "A"],
	"PAD_RETRY": ["Y", "Y"], "PAD_LANG": ["BACK", "BACK"], "PAD_DEBUG": ["START", "START"],
}


static var installed := false
const SETTINGS := "user://m2.cfg"


static func preferences(cfg: ConfigFile = null) -> Dictionary:
	# Individual values can be malformed even when the config file parses.
	if cfg == null:
		cfg = ConfigFile.new()
		if cfg.load(SETTINGS) != OK:
			cfg.clear()
	var sound = cfg.get_value("duel", "sound", 1)
	var shake = cfg.get_value("duel", "shake", 1)
	var assist = cfg.get_value("duel", "assist", true)
	var lang = cfg.get_value("duel", "lang", "zh_CN")
	return {
		"sound": clampi(sound, 0, 2) if sound is int else 1,
		"shake": clampi(shake, 0, 2) if shake is int else 1,
		"assist": assist if assist is bool else true,
		"lang": "en" if lang is String and lang == "en" else "zh_CN",
	}


static func install(persist := true) -> void:
	if installed:
		return
	installed = true
	for i in 2:
		var locale := Translation.new()
		locale.locale = ["zh_CN", "en"][i]
		for key in STRINGS:
			locale.add_message(key, STRINGS[key][i])
		var story := preload("res://ui/lastlight_text.gd").LINES
		for key in story:
			locale.add_message(key, story[key][i])
		var chapter := preload("res://ui/belltower_text.gd").LINES
		for key in chapter:
			locale.add_message(key, chapter[key][i])
		var coast := preload("res://ui/cindertide_text.gd").LINES
		for key in coast:
			locale.add_message(key,coast[key][i])
		var river := preload("res://ui/river_text.gd").LINES
		for key in river:
			locale.add_message(key,river[key][i])
		var foundry := preload("res://ui/foundry_text.gd").LINES
		for key in foundry:
			locale.add_message(key,foundry[key][i])
		var city:=preload("res://ui/citadel_text.gd").LINES
		for key in city:
			locale.add_message(key,city[key][i])
		var trials:=preload("res://ui/trial_text.gd").LINES
		for key in trials:
			locale.add_message(key,trials[key][i])
		var book := preload("res://ui/keepsake_text.gd").LINES
		for key in book:
			locale.add_message(key,book[key][i])
		TranslationServer.add_translation(locale)
	TranslationServer.set_locale(preferences().lang if persist else "zh_CN")


static func toggle_locale(persist := true) -> void:
	TranslationServer.set_locale("en" if TranslationServer.get_locale() == "zh_CN" else "zh_CN")
	if persist:
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS)
		cfg.set_value("duel", "lang", TranslationServer.get_locale())
		if cfg.save(SETTINGS) != OK:
			push_warning("Cannot save language")
