#include <amxmodx>
#include <amxmisc>
#include <engine>

native rehab_get_xp(id);
native rehab_get_level(id);
native rehab_get_cases(id);
native rehab_get_active_st(id);

#define PLUGIN_NAME    "REHAB Unified HUD Manager"
#define PLUGIN_VERSION "2.0.0"
#define PLUGIN_AUTHOR  "REHAB Development"

#define MAX_ROT_MSGS   64
#define MAX_ROT_LEN    192
#define TASK_MAIN_HUD  4101
#define TASK_ROT_HUD   4102

enum _:RotHudEntry
{
	Rot_R,
	Rot_G,
	Rot_B,
	Float:Rot_X,
	Float:Rot_Y,
	Rot_Effect,
	Rot_Text[MAX_ROT_LEN]
}

new bool:g_bShowMainHud[33];
new bool:g_bShowDmgHud[33];
new g_iKills[33];
new g_iDeaths[33];
new g_iAssists[33];
new Float:g_fDamageDealt[33][33];

new Array:g_aRotMsgs;
new g_iRotIndex = 0;

new g_pDmgWalls, g_pDmgSpec, g_pDmgHs;
new g_pRotInterval, g_pRotHold, g_pRotRandom;
new g_hDmgSync, g_hRotSync;

// ==========================================
// NATIVES
// ==========================================

public plugin_natives()
{
	register_native("rehab_hud_get_main", "Native_GetMain");
	register_native("rehab_hud_toggle_main", "Native_ToggleMain");
	register_native("rehab_hud_get_dmg", "Native_GetDmg");
	register_native("rehab_hud_toggle_dmg", "Native_ToggleDmg");
	register_native("rehab_hud_get_assists", "Native_GetAssists");
}

public Native_GetMain(plugin_id, params)    { new id = get_param(1); return (id > 0 && id <= 32) ? g_bShowMainHud[id] : 0; }
public Native_ToggleMain(plugin_id, params) { new id = get_param(1); if (id > 0 && id <= 32) g_bShowMainHud[id] = !g_bShowMainHud[id]; return g_bShowMainHud[id]; }
public Native_GetDmg(plugin_id, params)     { new id = get_param(1); return (id > 0 && id <= 32) ? g_bShowDmgHud[id] : 0; }
public Native_ToggleDmg(plugin_id, params)  { new id = get_param(1); if (id > 0 && id <= 32) g_bShowDmgHud[id] = !g_bShowDmgHud[id]; return g_bShowDmgHud[id]; }
public Native_GetAssists(plugin_id, params) { new id = get_param(1); return (id > 0 && id <= 32) ? g_iAssists[id] : 0; }

// ==========================================
// INIT & SHUTDOWN
// ==========================================

public plugin_init()
{
	register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);

	register_clcmd("say /showsebz", "Cmd_ToggleDmg");
	register_clcmd("say showsebz", "Cmd_ToggleDmg");

	g_pDmgWalls    = register_cvar("Bullet_Damage_NoShowWalls", "0");
	g_pDmgSpec     = register_cvar("Bullet_Show_Spec", "1");
	g_pDmgHs       = register_cvar("Bullet_Hs_Mode", "1");
	g_pRotInterval = register_cvar("hud_rot_interval", "30.0");
	g_pRotHold     = register_cvar("hud_rot_holdtime", "8.0");
	g_pRotRandom   = register_cvar("hud_rot_random", "0");

	g_hDmgSync = CreateHudSyncObj();
	g_hRotSync = CreateHudSyncObj();
	g_aRotMsgs = ArrayCreate(RotHudEntry);

	register_event("Damage", "Event_Damage", "b", "2!0", "3=0", "4!0");
	register_event("DeathMsg", "Event_DeathMsg", "a");
	register_event("ResetHUD", "Event_ResetHUD", "be");

	LoadRotatingHudIni();
	set_task(1.0, "Task_DrawMainHud", TASK_MAIN_HUD, _, _, "b");
}

public plugin_end()
{
	ArrayDestroy(g_aRotMsgs);
}

public client_putinserver(id)
{
	g_bShowMainHud[id] = true;
	g_bShowDmgHud[id] = true;
	g_iKills[id] = 0;
	g_iDeaths[id] = 0;
	g_iAssists[id] = 0;

	for (new i = 1; i != 33; i++)
	{
		g_fDamageDealt[id][i] = 0.0;
		g_fDamageDealt[i][id] = 0.0;
	}
}

public Event_ResetHUD(id)
{
	for (new i = 1; i != 33; i++)
		g_fDamageDealt[i][id] = 0.0;
}

public Cmd_ToggleDmg(id)
{
	g_bShowDmgHud[id] = !g_bShowDmgHud[id];
	client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Sebzes kijelzo: ^4%s", g_bShowDmgHud[id] ? "BE" : "KI");
	return PLUGIN_HANDLED;
}
// ==========================================
// BULLET DAMAGE & K/D/A TRACKING
// ==========================================

public Event_Damage(iVictim)
{
	new iAttacker, iWpn, iHitGroup;
	iAttacker = get_user_attacker(iVictim, iWpn, iHitGroup);

	if (!is_user_alive(iAttacker) || iAttacker == iVictim)
		return;

	if (get_user_team(iAttacker) == get_user_team(iVictim))
		return;

	new iDamage = read_data(2);
	g_fDamageDealt[iAttacker][iVictim] += float(iDamage);

	if (get_pcvar_num(g_pDmgWalls) && !is_visible(iAttacker, iVictim))
		return;

	new bool:bHs = (get_pcvar_num(g_pDmgHs) && iHitGroup == HIT_HEAD);
	ShowHitHud(iAttacker, iDamage, bHs);

	if (!get_pcvar_num(g_pDmgSpec))
		return;

	new iPlayers[32], iNum, iSpec;
	get_players(iPlayers, iNum, "bch");
	for (new i = 0; i != iNum; i++)
	{
		iSpec = iPlayers[i];
		if (entity_get_int(iSpec, EV_INT_iuser2) == iAttacker)
			ShowHitHud(iSpec, iDamage, bHs);
	}
}

ShowHitHud(id, iDamage, bool:bHeadshot)
{
	if (!g_bShowDmgHud[id])
		return;

	set_hudmessage(0, 255, 0, -1.0, 0.54, 0, 0.0, 1.0, 0.02, 0.05, -1);
	if (bHeadshot)
		ShowSyncHudMsg(id, g_hDmgSync, "HEADSHOT (-%d)", iDamage);
	else
		ShowSyncHudMsg(id, g_hDmgSync, "%d", iDamage);
}

public Event_DeathMsg()
{
	new iKiller = read_data(1);
	new iVictim = read_data(2);

	if (iVictim && is_user_connected(iVictim))
		g_iDeaths[iVictim]++;

	if (iKiller && iKiller != iVictim && is_user_connected(iKiller))
	{
		if (get_user_team(iKiller) != get_user_team(iVictim))
			g_iKills[iKiller]++;
	}

	if (iVictim && is_user_connected(iVictim))
	{
		new iVicTeam = get_user_team(iVictim);
		for (new i = 1; i != 33; i++)
		{
			if (i != iKiller && i != iVictim && is_user_connected(i) && get_user_team(i) != iVicTeam)
			{
				if (g_fDamageDealt[i][iVictim] >= 40.0)
					g_iAssists[i]++;
			}
			g_fDamageDealt[i][iVictim] = 0.0;
		}
	}
}

// ==========================================
// MAIN DHUD OVERLAY (Date, Time, KDA, Level/XP/Cases, StatTrak)
// ==========================================

public Task_DrawMainHud()
{
	new szDate[16], szTime[16];
	get_time("%Y.%m.%d", szDate, charsmax(szDate));
	get_time("%H:%M:%S", szTime, charsmax(szTime));

	new iPlayers[32], iNum, id;
	get_players(iPlayers, iNum, "ch");

	for (new i = 0; i != iNum; i++)
	{
		id = iPlayers[i];
		if (!g_bShowMainHud[id])
			continue;

		set_dhudmessage(185, 120, 255, -1.0, 0.015, 0, 0.0, 1.1, 0.0, 0.0);
		show_dhudmessage(id, "%s", szDate);

		set_dhudmessage(255, 165, 65, -1.0, 0.055, 0, 0.0, 1.1, 0.0, 0.0);
		show_dhudmessage(id, "%s", szTime);

		if (g_iDeaths[id] > g_iKills[id])
			set_dhudmessage(255, 95, 105, 0.02, 0.24, 0, 0.0, 1.1, 0.0, 0.0);
		else
			set_dhudmessage(85, 175, 255, 0.02, 0.24, 0, 0.0, 1.1, 0.0, 0.0);

		new iLv = rehab_get_level(id);
		new iXp = rehab_get_xp(id);
		new iCases = rehab_get_cases(id);
		show_dhudmessage(id, "Oles: %d^nHalal: %d^nAssziszt: %d^nSzint: %d (%d/%d XP)^nLadak: %d",
			g_iKills[id], g_iDeaths[id], g_iAssists[id], iLv, iXp, iLv * 250, iCases);

		new iSt = rehab_get_active_st(id);
if (iSt >= 0 && is_user_alive(id))
{
set_dhudmessage(255, 185, 45, 0.88, 0.87, 0, 0.0, 1.1, 0.0, 0.0);
show_dhudmessage(id, "StatTrak: %d", iSt);
}
	}
}

// ==========================================
// ROTATING SERVER ANNOUNCEMENTS (rotating_hud.ini)
// ==========================================

LoadRotatingHudIni()
{
	new szCfgDir[64], szFile[192];
	get_configsdir(szCfgDir, charsmax(szCfgDir));
	formatex(szFile, charsmax(szFile), "%s/rotating_hud.ini", szCfgDir);

	if (!file_exists(szFile))
	{
		new f = fopen(szFile, "wt");
		if (f)
		{
			fputs(f, "; Format: ^"R G B^" ^"X Y^" ^"Effect^" ^"Your message here^"^n");
			fputs(f, "^"0 200 255^" ^"-1.0 0.18^" ^"0^" ^"Welcome to REHAB CS 1.6!\nPress B or T for menu.^"^n");
			fputs(f, "^"0 255 100^" ^"-1.0 0.80^" ^"2^" ^"Hold E while falling to deploy your parachute!^"^n");
			fclose(f);
		}
	}

	new f = fopen(szFile, "rt");
	if (!f) return;

	new szLine[320], szColor[24], szPos[24], szEff[8], szMsg[MAX_ROT_LEN];
	new szR[6], szG[6], szB[6], szX[10], szY[10];
	new eData[RotHudEntry];

	while (!feof(f) && ArraySize(g_aRotMsgs) != MAX_ROT_MSGS)
	{
		fgets(f, szLine, charsmax(szLine));
		trim(szLine);

		if (!szLine[0] || szLine[0] == ';' || (szLine[0] == '/' && szLine[1] == '/'))
			continue;

		if (parse(szLine, szColor, charsmax(szColor), szPos, charsmax(szPos), szEff, charsmax(szEff), szMsg, charsmax(szMsg)) != 4)
			continue;

		parse(szColor, szR, charsmax(szR), szG, charsmax(szG), szB, charsmax(szB));
		parse(szPos, szX, charsmax(szX), szY, charsmax(szY));

		eData[Rot_R] = clamp(str_to_num(szR), 0, 255);
		eData[Rot_G] = clamp(str_to_num(szG), 0, 255);
		eData[Rot_B] = clamp(str_to_num(szB), 0, 255);
		eData[Rot_X] = str_to_float(szX);
		eData[Rot_Y] = str_to_float(szY);
		eData[Rot_Effect] = clamp(str_to_num(szEff), 0, 2);

		replace_all(szMsg, charsmax(szMsg), "\n", "^n");
		copy(eData[Rot_Text], charsmax(eData[Rot_Text]), szMsg);

		ArrayPushArray(g_aRotMsgs, eData);
	}
	fclose(f);

	if (ArraySize(g_aRotMsgs) > 0)
	{
		new Float:fInterval = floatmax(1.0, get_pcvar_float(g_pRotInterval));
		set_task(fInterval, "Task_ShowNextRotHud", TASK_ROT_HUD, _, _, "b");
	}
}

public Task_ShowNextRotHud()
{
	new iTotal = ArraySize(g_aRotMsgs);
	if (iTotal == 0) return;

	if (get_pcvar_num(g_pRotRandom))
		g_iRotIndex = random(iTotal);
	else if (g_iRotIndex >= iTotal)
		g_iRotIndex = 0;

	new eData[RotHudEntry];
	ArrayGetArray(g_aRotMsgs, g_iRotIndex, eData);
	g_iRotIndex++;

	set_hudmessage(
		eData[Rot_R],
		eData[Rot_G],
		eData[Rot_B],
		eData[Rot_X],
		eData[Rot_Y],
		eData[Rot_Effect],
		0.5,
		get_pcvar_float(g_pRotHold),
		0.5,
		0.5,
		-1
	);

	new iPlayers[32], iNum;
	get_players(iPlayers, iNum, "ch");
	for (new i = 0; i != iNum; i++)
		ShowSyncHudMsg(iPlayers[i], g_hRotSync, "%s", eData[Rot_Text]);
}
