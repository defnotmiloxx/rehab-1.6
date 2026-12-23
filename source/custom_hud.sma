#include <amxmodx>

new g_iKills[33]
new g_iDeaths[33]
new g_iAssists[33]
new Float:g_fDamageDealt[33][33]

new g_hSyncDate, g_hSyncTime, g_hSyncKDA, g_hSyncStatTrak

public plugin_init()
{
	register_plugin("Custom HUD: Date/Time/KDA/StatTrak", "8.1", "Custom")

	g_hSyncDate     = CreateHudSyncObj()
	g_hSyncTime     = CreateHudSyncObj()
	g_hSyncKDA      = CreateHudSyncObj()
	g_hSyncStatTrak = CreateHudSyncObj()

	register_event("Damage", "Event_Damage", "b", "2!0", "3=0", "4!0")
	register_event("DeathMsg", "Event_DeathMsg", "a")
	register_event("ResetHUD", "Event_ResetHUD", "be")

	set_task(1.0, "Task_DrawHud", 1001, _, _, "b")
}

public client_connect(id)
{
	g_iKills[id] = 0
	g_iDeaths[id] = 0
	g_iAssists[id] = 0

	for (new i = 1; i <= 32; i++)
	{
		g_fDamageDealt[id][i] = 0.0
		g_fDamageDealt[i][id] = 0.0
	}
}

public Event_ResetHUD(id)
{
	for (new i = 1; i <= 32; i++)
		g_fDamageDealt[i][id] = 0.0
}

public Event_Damage(iVictim)
{
	new iAttacker = get_user_attacker(iVictim)
	if (!iAttacker || iAttacker == iVictim || !is_user_connected(iAttacker))
		return

	if (get_user_team(iAttacker) != get_user_team(iVictim))
	{
		new iDmg = read_data(2)
		g_fDamageDealt[iAttacker][iVictim] += float(iDmg)
	}
}

public Event_DeathMsg()
{
	new iKiller = read_data(1)
	new iVictim = read_data(2)

	if (iVictim && is_user_connected(iVictim))
		g_iDeaths[iVictim]++

	if (iKiller && iKiller != iVictim && is_user_connected(iKiller))
	{
		if (get_user_team(iKiller) != get_user_team(iVictim))
			g_iKills[iKiller]++
	}

	if (iVictim && is_user_connected(iVictim))
	{
		new iVictimTeam = get_user_team(iVictim)
		for (new i = 1; i <= 32; i++)
		{
			if (i != iKiller && i != iVictim && is_user_connected(i) && get_user_team(i) != iVictimTeam)
			{
				if (g_fDamageDealt[i][iVictim] >= 40.0)
					g_iAssists[i]++
			}
			g_fDamageDealt[i][iVictim] = 0.0
		}
	}
}

public Task_DrawHud()
{
	new szDate[16], szTime[16]
	get_time("%Y.%m.%d", szDate, charsmax(szDate))
	get_time("%H:%M:%S", szTime, charsmax(szTime))

	new players[32], num, id
	get_players(players, num, "ch")

	for (new i = 0; i < num; i++)
	{
		id = players[i]

		// 1. Top-Center: Date -> RICH LAVENDER PURPLE
		set_hudmessage(185, 120, 255, -1.0, 0.015, 0, 0.0, 1.2, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncDate, "%s", szDate)

		// 2. Top-Center (below Date): Time -> WARM AMBER ORANGE
		set_hudmessage(255, 165, 65, -1.0, 0.045, 0, 0.0, 1.2, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncTime, "%s", szTime)

		// 3. Top-Left (under Radar): K/D/A -> SKY BLUE (or CORAL RED if negative K/D)
		if (g_iDeaths[id] > g_iKills[id])
			set_hudmessage(255, 95, 105, 0.02, 0.25, 0, 0.0, 1.2, 0.0, 0.0, -1)
		else
			set_hudmessage(85, 175, 255, 0.02, 0.25, 0, 0.0, 1.2, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncKDA, "K: %d  D: %d  A: %d", g_iKills[id], g_iDeaths[id], g_iAssists[id])

		// 4. Bottom-Right (above Ammo/Money): StatTrak -> GOLDEN YELLOW
		set_hudmessage(255, 220, 85, 0.84, 0.81, 0, 0.0, 1.2, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncStatTrak, "StatTrak: %d", g_iKills[id])
	}
}
