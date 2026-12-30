extends RefCounted
## Text keys shared by HUD, controls and the debug overlay.
const STRINGS := {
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


static func install(persist := true) -> void:
	if installed:
		return
	installed = true
	for i in 2:
		var locale := Translation.new()
		locale.locale = ["zh_CN", "en"][i]
		for key in STRINGS:
			locale.add_message(key, STRINGS[key][i])
		TranslationServer.add_translation(locale)
	var cfg := ConfigFile.new()
	var en: bool = persist and cfg.load(SETTINGS) == OK and cfg.get_value("duel", "lang", "zh_CN") == "en"
	TranslationServer.set_locale("en" if en else "zh_CN")


static func toggle_locale(persist := true) -> void:
	TranslationServer.set_locale("en" if TranslationServer.get_locale() == "zh_CN" else "zh_CN")
	if persist:
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS)
		cfg.set_value("duel", "lang", TranslationServer.get_locale())
		if cfg.save(SETTINGS) != OK:
			push_warning("Cannot save language")
