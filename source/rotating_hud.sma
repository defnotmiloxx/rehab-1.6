#include <amxmodx>
#include <amxmisc>

#define MAX_MESSAGES 64
#define MAX_MSG_LEN  192

enum _:HudEntry
{
	Hud_R,
	Hud_G,
	Hud_B,
	Float:Hud_X,
	Float:Hud_Y,
	Hud_Effect,
	Hud_Text[MAX_MSG_LEN]
}

new Array:g_aMessages
new g_iCurrentIndex = 0
new g_hHudSync
new g_pInterval, g_pHoldTime, g_pRandom

public plugin_init()
{
	register_plugin("Rotating HUD Messages (Per-Line)", "2.0", "Custom")

	g_pInterval = register_cvar("hud_rot_interval", "30.0") // Seconds between messages
	g_pHoldTime = register_cvar("hud_rot_holdtime", "8.0")  // Seconds message stays visible
	g_pRandom   = register_cvar("hud_rot_random", "0")      // 0 = sequential, 1 = random

	g_aMessages = ArrayCreate(HudEntry)
	g_hHudSync = CreateHudSyncObj()

	LoadHudConfig()
}

public plugin_end()
{
	ArrayDestroy(g_aMessages)
}

LoadHudConfig()
{
	new szCfgDir[64], szFile[192]
	get_configsdir(szCfgDir, charsmax(szCfgDir))
	formatex(szFile, charsmax(szFile), "%s/rotating_hud.ini", szCfgDir)

	if (!file_exists(szFile))
	{
		new f = fopen(szFile, "wt")
		if (f)
		{
			fputs(f, "; Format: ^"R G B^" ^"X Y^" ^"Effect^" ^"Your message here^"^n")
			fputs(f, "; R G B  = Color 0-255 (e.g., ^"255 0 0^" = Red, ^"0 255 0^" = Green, ^"0 200 255^" = Cyan)^n")
			fputs(f, "; X Y    = Position (-1.0 = center; X: 0.0 left -> 1.0 right; Y: 0.0 top -> 1.0 bottom)^n")
			fputs(f, "; Effect = 0 (none), 1 (flicker), 2 (typewriter)^n")
			fputs(f, "; Use \n inside the message for a new line.^n^n")
			fputs(f, "^"0 200 255^" ^"-1.0 0.18^" ^"0^" ^"Welcome to REHAB CS 1.6!\nType /weapons to pick your loadout.^"^n")
			fputs(f, "^"0 255 100^" ^"-1.0 0.80^" ^"2^" ^"Hold E while falling to deploy your parachute!^"^n")
			fputs(f, "^"255 60 60^" ^"0.05 0.35^" ^"1^" ^"Respect all players and admins.\nHave fun!^"^n")
			fclose(f)
		}
	}

	new f = fopen(szFile, "rt")
	if (!f)
		return

	new szLine[320], szColor[24], szPos[24], szEff[8], szMsg[MAX_MSG_LEN]
	new szR[6], szG[6], szB[6], szX[10], szY[10]
	new eData[HudEntry]

	while (!feof(f) && ArraySize(g_aMessages) < MAX_MESSAGES)
	{
		fgets(f, szLine, charsmax(szLine))
		trim(szLine)

		if (!szLine[0] || szLine[0] == ';' || (szLine[0] == '/' && szLine[1] == '/'))
			continue

		if (parse(szLine, szColor, charsmax(szColor), szPos, charsmax(szPos), szEff, charsmax(szEff), szMsg, charsmax(szMsg)) < 4)
			continue

		parse(szColor, szR, charsmax(szR), szG, charsmax(szG), szB, charsmax(szB))
		parse(szPos, szX, charsmax(szX), szY, charsmax(szY))

		eData[Hud_R] = clamp(str_to_num(szR), 0, 255)
		eData[Hud_G] = clamp(str_to_num(szG), 0, 255)
		eData[Hud_B] = clamp(str_to_num(szB), 0, 255)
		eData[Hud_X] = str_to_float(szX)
		eData[Hud_Y] = str_to_float(szY)
		eData[Hud_Effect] = clamp(str_to_num(szEff), 0, 2)

		replace_all(szMsg, charsmax(szMsg), "\n", "^n")
		copy(eData[Hud_Text], charsmax(eData[Hud_Text]), szMsg)

		ArrayPushArray(g_aMessages, eData)
	}
	fclose(f)

	if (ArraySize(g_aMessages) > 0)
	{
		new Float:fInterval = floatmax(1.0, get_pcvar_float(g_pInterval))
		set_task(fInterval, "Task_ShowNextHud", .flags = "b")
	}
}

public Task_ShowNextHud()
{
	new iTotal = ArraySize(g_aMessages)
	if (iTotal <= 0)
		return

	if (get_pcvar_num(g_pRandom))
	{
		g_iCurrentIndex = random(iTotal)
	}
	else if (g_iCurrentIndex >= iTotal)
	{
		g_iCurrentIndex = 0
	}

	new eData[HudEntry]
	ArrayGetArray(g_aMessages, g_iCurrentIndex, eData)
	g_iCurrentIndex++

	set_hudmessage(
		eData[Hud_R],
		eData[Hud_G],
		eData[Hud_B],
		eData[Hud_X],
		eData[Hud_Y],
		eData[Hud_Effect],
		0.5,
		get_pcvar_float(g_pHoldTime),
		0.5,
		0.5,
		-1
	)

	new players[32], num
	get_players(players, num, "ch")
	for (new i = 0; i < num; i++)
		ShowSyncHudMsg(players[i], g_hHudSync, "%s", eData[Hud_Text])
}
