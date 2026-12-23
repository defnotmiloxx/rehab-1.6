#include <amxmodx>
#include <amxmisc>

#define PLUGIN_NAME    "REHAB Audio Manager (Round Music + Quake)"
#define PLUGIN_VERSION "1.0.0"
#define PLUGIN_AUTHOR  "REHAB Development"

// ==========================================
// ROUND END MUSIC DATA
// ==========================================

new g_szRoundSounds[33][64];
new g_iRoundSoundCount = 0;
new g_iRoundSoundIndex = 0;
new g_pMusicStopOnStart;

// ==========================================
// QUAKE SOUNDS DATA
// ==========================================

new g_iStreakKills[33];
new g_iRoundKills[33];
new g_iTopRoundKiller = 0;
new g_iFirstBlood = 0;
new bool:g_bDiedThisRound[33];

new const g_iStreakLevels[13] = { 3, 5, 7, 9, 11, 13, 16, 19, 22, 25, 28, 31, 35 };

new const g_szStreakSounds[13][] =
{
	"qs/rampage.wav",
	"qs/killingspree.wav",
	"qs/dominating.wav",
	"qs/unstoppable.wav",
	"qs/ultrakill.wav",
	"qs/eagleeye.wav",
	"qs/ownage.wav",
	"qs/ludicrouskill.wav",
	"qs/headhunter.wav",
	"qs/whickedsick.wav",
	"qs/monsterkill.wav",
	"qs/holyshit.wav",
	"qs/godlike.wav"
};

new const g_szStreakMsgs[13][] =
{
	"RAMPAGE",
	"KILLING_SPREE",
	"DOMINATING",
	"UNSTOPPABLE",
	"ULTRA_KILL",
	"EAGLE_EYE",
	"OWNAGE",
	"LUDICROUS_KILL",
	"HEAD_HUNTER",
	"WHICKED_SICK",
	"MONSTER_KILL",
	"HOLY_SHIT",
	"GODLIKE"
};

new g_pQsEnable, g_pQsStreak, g_pQsFirstBlood, g_pQsHeadshot, g_pQsKnife, g_pQsHattrick, g_pQsFlawless;
new g_hQsHudSync;

// ==========================================
// PRECACHE & INIT
// ==========================================

public plugin_precache()
{
	LoadRoundEndIni();
	for (new i = 1; i <= g_iRoundSoundCount; i++)
		precache_sound(g_szRoundSounds[i]);

	for (new i = 0; i != 13; i++)
		precache_sound(g_szStreakSounds[i]);

	precache_sound("qs/firstblood.wav");
	precache_sound("qs/headshot.wav");
	precache_sound("qs/humiliatingdefeat.wav");
	precache_sound("qs/hattrick.wav");
	precache_sound("qs/flawlessvictory.wav");
}

public plugin_init()
{
	register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);

	register_dictionary("quakesounds.txt");
	register_dictionary("common.txt");

	// Round-end music cvars
	g_pMusicStopOnStart = register_cvar("re_start_off", "0");

	// Quake sounds cvars & admin command
	register_concmd("amx_quakesounds", "Cmd_ToggleQuake", ADMIN_RCON);
	g_pQsEnable     = register_cvar("qs_enable", "1");
	g_pQsStreak     = register_cvar("qs_streak", "1");
	g_pQsFirstBlood = register_cvar("qs_firstblood", "1");
	g_pQsHeadshot   = register_cvar("qs_headshot", "1");
	g_pQsKnife      = register_cvar("qs_humiliatingdefeat", "1");
	g_pQsHattrick   = register_cvar("qs_hattrick", "4");
	g_pQsFlawless   = register_cvar("qs_flawlessvictory", "6");

	// Unified Audio Events
	register_event("DeathMsg", "Event_DeathMsg", "a", "1>0");
	register_event("DeathMsg", "Event_Headshot", "a", "3=1");
	register_event("DeathMsg", "Event_KnifeKill", "a", "4&kni");
	register_event("SendAudio", "Event_RoundAudioEnd", "a", "2=%!MRAD_terwin", "2=%!MRAD_ctwin", "2=%!MRAD_rounddraw");
	register_event("SendAudio", "Event_CtWin", "a", "2=%!MRAD_ctwin");
	register_event("SendAudio", "Event_TWin", "a", "2=%!MRAD_terwin");

	register_logevent("LogEvent_GameCommencing", 2, "1=Game_Commencing");
	register_logevent("LogEvent_RoundStart", 2, "1=Round_Start");
	register_logevent("LogEvent_RoundEnd", 2, "1=Round_End");

	g_hQsHudSync = CreateHudSyncObj();
}

public plugin_cfg()
{
	new szCfgDir[64], szFile[192];
	get_configsdir(szCfgDir, charsmax(szCfgDir));
	formatex(szFile, charsmax(szFile), "%s/round_end.cfg", szCfgDir);

	if (file_exists(szFile))
		server_cmd("exec %s", szFile);
}

public client_connect(id)
{
	g_iStreakKills[id] = 0;
	g_iRoundKills[id] = 0;
	g_bDiedThisRound[id] = false;
	g_iTopRoundKiller = 0;
}

// ==========================================
// ROUND-END MUSIC
// ==========================================

LoadRoundEndIni()
{
	new szCfgDir[64], szFile[192];
	get_configsdir(szCfgDir, charsmax(szCfgDir));
	formatex(szFile, charsmax(szFile), "%s/round_end.ini", szCfgDir);

	new f = fopen(szFile, "r");
	if (!f) return;

	new iLen = 1, szBuf[256];
	while (!feof(f) && iLen != sizeof(g_szRoundSounds))
	{
		fgets(f, szBuf, charsmax(szBuf));
		trim(szBuf);

		if (szBuf[0] == '"')
		{
			parse(szBuf, g_szRoundSounds[iLen], charsmax(g_szRoundSounds[]));
			iLen++;
		}
	}

	g_iRoundSoundCount = iLen - 1;
	fclose(f);
}

public LogEvent_RoundStart()
{
	if (get_pcvar_num(g_pQsFirstBlood) >= 2)
		g_iFirstBlood = 1;

	for (new i = 1; i != 33; i++)
		g_bDiedThisRound[i] = false;

	if (!get_pcvar_num(g_pMusicStopOnStart))
		return;

	new iPlayers[32], iNum;
	get_players(iPlayers, iNum, "ch");
	for (new i = 0; i != iNum; i++)
		client_cmd(iPlayers[i], "mp3 stop");
}

public LogEvent_RoundEnd()
{
	if (g_iRoundSoundCount == 0)
		return;

	if (g_iRoundSoundIndex >= g_iRoundSoundCount)
		g_iRoundSoundIndex = 0;

	g_iRoundSoundIndex++;

	new iPlayers[32], iNum;
	get_players(iPlayers, iNum, "ch");
	for (new i = 0; i != iNum; i++)
		client_cmd(iPlayers[i], "mp3 play ^"sound/%s^"", g_szRoundSounds[g_iRoundSoundIndex]);
}

// ==========================================
// QUAKE KILLSTREAKS & SPECIAL EVENTS
// ==========================================

public Cmd_ToggleQuake(id, level)
{
	if (!(get_user_flags(id) & level))
		return PLUGIN_HANDLED;

	new szArg[4];
	read_argv(1, szArg, charsmax(szArg));

	if (equali(szArg, "1"))
	{
		set_pcvar_num(g_pQsEnable, 1);
		console_print(id, "[REHAB AUDIO] Quake Sounds: ON");
	}
	else if (equali(szArg, "0"))
	{
		set_pcvar_num(g_pQsEnable, 0);
		console_print(id, "[REHAB AUDIO] Quake Sounds: OFF");
	}
	return PLUGIN_HANDLED;
}

public LogEvent_GameCommencing()
{
	g_iFirstBlood = 1;
}

public Event_DeathMsg()
{
	if (!get_pcvar_num(g_pQsEnable))
		return;

	new iKiller = read_data(1);
	new iVictim = read_data(2);

	g_iStreakKills[iVictim] = 0;
	g_bDiedThisRound[iVictim] = true;

	if (iKiller == iVictim)
		return;

	if (get_pcvar_num(g_pQsStreak))
	{
		g_iStreakKills[iKiller]++;
		for (new i = 0; i != 13; i++)
		{
			if (g_iStreakKills[iKiller] == g_iStreakLevels[i])
			{
				new szName[32];
				get_user_name(iKiller, szName, charsmax(szName));
				set_hudmessage(200, 200, 200, -1.0, 0.27, 0, 6.0, 5.0);
				ShowSyncHudMsg(0, g_hQsHudSync, "%L", LANG_SERVER, g_szStreakMsgs[i], szName);
				client_cmd(0, "spk %s", g_szStreakSounds[i]);
			}
		}
	}

	if (get_pcvar_num(g_pQsFirstBlood) && g_iFirstBlood)
	{
		new szName[32];
		get_user_name(iKiller, szName, charsmax(szName));
		set_hudmessage(200, 200, 200, -1.0, 0.27, 0, 6.0, 5.0);
		ShowSyncHudMsg(0, g_hQsHudSync, "%L", LANG_SERVER, "FIRST_BLOOD", szName);
		client_cmd(0, "spk qs/firstBlood");
		g_iFirstBlood = 0;
	}

	if (get_pcvar_num(g_pQsHattrick))
	{
		g_iRoundKills[iKiller]++;
		UpdateRoundTopKiller();
	}
}

UpdateRoundTopKiller()
{
	new iPlayers[32], iNum, iBest = 0;
	get_players(iPlayers, iNum);
	g_iTopRoundKiller = 0;

	for (new i = 0; i != iNum; i++)
	{
		new id = iPlayers[i];
		if (g_iRoundKills[id] > iBest)
		{
			iBest = g_iRoundKills[id];
			g_iTopRoundKiller = id;
		}
		else if (g_iRoundKills[id] == iBest && iBest > 0)
		{
			g_iTopRoundKiller = 0;
		}
	}
}

public Event_Headshot()
{
	if (!get_pcvar_num(g_pQsEnable)) return;
	new iMode = get_pcvar_num(g_pQsHeadshot);
	if (iMode == 1) client_cmd(read_data(1), "spk qs/headshot");
	else if (iMode >= 2) client_cmd(0, "spk qs/headshot");
}

public Event_KnifeKill()
{
	if (!get_pcvar_num(g_pQsEnable)) return;
	new iMode = get_pcvar_num(g_pQsKnife);
	if (iMode == 1) client_cmd(read_data(1), "spk qs/humiliatingdefeat");
	else if (iMode >= 2) client_cmd(0, "spk qs/humiliatingdefeat");
}

public Event_RoundAudioEnd()
{
	if (!get_pcvar_num(g_pQsEnable) || !get_pcvar_num(g_pQsHattrick))
		return;

	if (g_iTopRoundKiller != 0 && g_iRoundKills[g_iTopRoundKiller] >= get_pcvar_num(g_pQsHattrick))
		set_task(3.0, "Task_Hattrick", g_iTopRoundKiller);

	for (new i = 1; i != 33; i++)
		g_iRoundKills[i] = 0;
	g_iTopRoundKiller = 0;
}

public Task_Hattrick(id)
{
	if (!is_user_connected(id)) return;
	new szName[32];
	get_user_name(id, szName, charsmax(szName));
	set_hudmessage(200, 200, 200, -1.0, 0.27, 0, 6.0, 5.0);
	ShowSyncHudMsg(0, g_hQsHudSync, "%L", LANG_SERVER, "HATTRICK", szName);
	client_cmd(0, "spk qs/hattrick");
}

public Event_CtWin() { CheckFlawless("CT"); }
public Event_TWin()  { CheckFlawless("TERRORIST"); }

CheckFlawless(const szTeam[])
{
	if (!get_pcvar_num(g_pQsEnable) || !get_pcvar_num(g_pQsFlawless))
		return;

	new iPlayers[32], iNum;
	get_players(iPlayers, iNum, "e", szTeam);
	for (new i = 0; i != iNum; i++)
	{
		if (!is_user_alive(iPlayers[i]) && g_bDiedThisRound[iPlayers[i]])
			return;
	}

	set_task(1.5, "Task_Flawless", szTeam[0]);
}

public Task_Flawless(iTeamChar)
{
	set_hudmessage(200, 200, 200, 0.64, 0.85, 0, 6.0, 10.0);
	show_hudmessage(0, "%L", LANG_SERVER, iTeamChar == 'C' ? "FLAWLESS_VICTORY_CT" : "FLAWLESS_VICTORY_T");
	client_cmd(0, "speak qs/flawlessvictory");
}
