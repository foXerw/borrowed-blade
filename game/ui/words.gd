extends RefCounted
## Text keys shared by HUD, controls and the debug overlay.
const STRINGS := {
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


static func install() -> void:
	for i in 2:
		var locale := Translation.new()
		locale.locale = ["zh_CN", "en"][i]
		for key in STRINGS:
			locale.add_message(key, STRINGS[key][i])
		TranslationServer.add_translation(locale)
	TranslationServer.set_locale("zh_CN")
