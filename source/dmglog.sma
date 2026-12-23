#include <amxmodx>
#include <engine>

#define VERSION "2.0"

new pCvar_Walls, pCvar_ShowSpec, pCvar_HsMode, pCvar_Color;
new bool:g_bShowHud[33];
new g_hHudSync;

public plugin_init()
{
	register_plugin("Bullet Damage (Under Crosshair)", VERSION, "Custom");

	register_event("Damage", "Event_Damage", "b", "2!0", "3=0", "4!0");
	register_clcmd("say /showsebz", "Cmd_ToggleHud");
	register_clcmd("say showsebz", "Cmd_ToggleHud");

	g_hHudSync = CreateHudSyncObj();

	pCvar_Walls    = register_cvar("Bullet_Damage_NoShowWalls", "0");
	pCvar_ShowSpec = register_cvar("Bullet_Show_Spec", "1");
	pCvar_HsMode   = register_cvar("Bullet_Hs_Mode", "1");        // 0 = number only, 1 = "HEADSHOT" on headshot
	pCvar_Color    = register_cvar("Color_RGB_Attacker", "000255000");
}

public client_putinserver(id)
{
	g_bShowHud[id] = true;
}

public Cmd_ToggleHud(id)
{
	g_bShowHud[id] = !g_bShowHud[id];
	client_print(id, print_chat, "[ Sebzes kijelzo %s ] STATUS : %s", VERSION, g_bShowHud[id] ? "ON" : "OFF");
	return PLUGIN_HANDLED;
}

public Event_Damage(iVictim)
{
	new iAttacker, iWpn, iHitGroup;
	iAttacker = get_user_attacker(iVictim, iWpn, iHitGroup);

	if (!is_user_alive(iAttacker) || iAttacker == iVictim)
		return;

	if (get_user_team(iAttacker) == get_user_team(iVictim))
		return;

	if (get_pcvar_num(pCvar_Walls) && !is_visible(iAttacker, iVictim))
		return;

	new iDamage = read_data(2);
	new bool:bHeadshot = (get_pcvar_num(pCvar_HsMode) && iHitGroup == HIT_HEAD);

	ShowHitHud(iAttacker, iDamage, bHeadshot);

	if (!get_pcvar_num(pCvar_ShowSpec))
		return;

	new iPlayers[32], iNum, iSpec;
	get_players(iPlayers, iNum, "bch");
	for (new i = 0; i != iNum; i++)
	{
		iSpec = iPlayers[i];
		if (entity_get_int(iSpec, EV_INT_iuser2) == iAttacker)
			ShowHitHud(iSpec, iDamage, bHeadshot);
	}
}

ShowHitHud(id, iDamage, bool:bHeadshot)
{
	if (!g_bShowHud[id])
		return;

	new iColor = get_pcvar_num(pCvar_Color);
	new R = iColor / 1000000;
	new G = (iColor % 1000000) / 1000;
	new B = iColor % 1000;

	// Centered horizontally (-1.0), placed cleanly below the crosshair (0.54)
	set_hudmessage(R, G, B, -1.0, 0.54, 0, 0.0, 1.0, 0.02, 0.05, -1);

	if (bHeadshot)
		ShowSyncHudMsg(id, g_hHudSync, "HEADSHOT (-%d)", iDamage);
	else
		ShowSyncHudMsg(id, g_hHudSync, "%d", iDamage);
}
