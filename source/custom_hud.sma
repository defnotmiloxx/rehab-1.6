#include <amxmodx>

new g_iKills[33]
new g_iDeaths[33]
new g_iAssists[33]
new Float:g_fDamageDealt[33][33]

new g_hSyncDate, g_hSyncTime, g_hSyncStatTrak, g_hSyncKDA

public plugin_init()
{
	register_plugin("Pastel HUD: Date/Time/StatTrak/KDA", "8.0", "Custom")

	g_hSyncDate     = CreateHudSyncObj()
	g_hSyncTime     = CreateHudSyncObj()
	g_hSyncStatTrak = CreateHudSyncObj()
	g_hSyncKDA      = CreateHudSyncObj()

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

	// Award an Assist to any teammate who dealt >= 40 damage to the victim (excluding the killer)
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

		// 1. Top-Center: Date -> PASTEL BLUE
		set_hudmessage(145, 195, 255, -1.0, 0.02, 0, 0.0, 1.2, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncDate, "%s", szDate)

		// 2. Top-Center (Line 2): Time -> PASTEL YELLOW
		set_hudmessage(255, 240, 150, -1.0, 0.055, 0, 0.0, 1.2, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncTime, "%s", szTime)

		// 3. Bottom-Left (Above HP/Armor): StatTrak -> PASTEL PURPLE
		set_hudmessage(205, 165, 255, 0.02, 0.84, 0, 0.0, 1.2, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncStatTrak, "StatTrak: %d", g_iKills[id])

		// 4. Bottom-Right (Above Ammo/Money): K/D/A -> PASTEL ORANGE (or PASTEL RED if negative K/D)
		if (g_iDeaths[id] > g_iKills[id])
			set_hudmessage(255, 135, 145, 0.80, 0.81, 0, 0.0, 1.2, 0.0, 0.0, -1)
		else
			set_hudmessage(255, 190, 130, 0.80, 0.81, 0, 0.0, 1.2, 0.0, 0.0, -1)

		ShowSyncHudMsg(id, g_hSyncKDA, "K: %d  D: %d  A: %d", g_iKills[id], g_iDeaths[id], g_iAssists[id])
	}
}
