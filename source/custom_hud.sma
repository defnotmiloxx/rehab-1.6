#include <amxmodx>

// HideWeapon bitflags:
// (1<<1) = Flashlight
// (1<<4) = Round Timer
// (1<<5) = Money
// Note: (1<<3) is omitted because in CS 1.6 (1<<3) also hides the Minimap/Radar.
#define HIDE_DEFAULT_HUD ((1<<1) | (1<<4) | (1<<5))

new g_iKills[33]
new g_iArmor[33]
new g_iRoundTimeLeft = 0
new Float:g_fRoundStartTime = 0.0
new g_iMsgHideWeapon

new g_hSyncLeft, g_hSyncTimer, g_hSyncRight

public plugin_init()
{
	register_plugin("Custom HUD Complete", "5.0", "Custom")

	g_hSyncLeft  = CreateHudSyncObj()
	g_hSyncTimer = CreateHudSyncObj()
	g_hSyncRight = CreateHudSyncObj()

	g_iMsgHideWeapon = get_user_msgid("HideWeapon")
	register_message(g_iMsgHideWeapon, "Message_HideWeapon")

	register_event("DeathMsg", "Event_DeathMsg", "a")
	register_event("Battery", "Event_Battery", "be")
	register_event("RoundTime", "Event_RoundTime", "bc")
	register_event("ResetHUD", "Event_ResetHUD", "be")

	set_task(0.25, "Task_DrawHud", 1001, _, _, "b")
}

public client_connect(id)
{
	g_iKills[id] = 0
	g_iArmor[id] = 0
}

public Message_HideWeapon(iMsgId, iDest, id)
{
	if (is_user_alive(id))
		set_msg_arg_int(1, ARG_BYTE, get_msg_arg_int(1) | HIDE_DEFAULT_HUD)
	return PLUGIN_CONTINUE
}

public Event_ResetHUD(id)
{
	if (is_user_alive(id))
	{
		message_begin(MSG_ONE, g_iMsgHideWeapon, _, id)
		write_byte(HIDE_DEFAULT_HUD)
		message_end()

		client_cmd(id, "drawradar")
	}
}

public Event_Battery(id)
{
	g_iArmor[id] = read_data(1)
}

public Event_RoundTime()
{
	g_iRoundTimeLeft = read_data(1)
	g_fRoundStartTime = get_gametime()
}

public Event_DeathMsg()
{
	new iKiller = read_data(1)
	new iVictim = read_data(2)

	if (!iKiller || iKiller == iVictim || !is_user_connected(iKiller))
		return

	if (get_user_team(iKiller) != get_user_team(iVictim))
		g_iKills[iKiller]++
}

public Task_DrawHud()
{
	new iRemaining = max(0, g_iRoundTimeLeft - floatround(get_gametime() - g_fRoundStartTime, floatround_floor))
	new iMins = iRemaining / 60
	new iSecs = iRemaining % 60

	new players[32], num, id, iHp, iWeapon, iClip, iBpAmmo
	get_players(players, num, "ch")

	for (new i = 0; i < num; i++)
	{
		id = players[i]
		if (!is_user_alive(id))
			continue

		iHp = get_user_health(id)
		iWeapon = get_user_weapon(id, iClip, iBpAmmo)

		// Bottom-Left: Custom HP & Armor (above default numbers)
		if (iHp <= 25)
			set_hudmessage(255, 45, 45, 0.03, 0.85, 0, 0.0, 0.4, 0.0, 0.0, -1)
		else
			set_hudmessage(0, 220, 255, 0.03, 0.85, 0, 0.0, 0.4, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncLeft, "HP: %d  |  AP: %d", iHp, g_iArmor[id])

		// Bottom-Center: Custom Round Timer
		set_hudmessage(255, 255, 255, -1.0, 0.85, 0, 0.0, 0.4, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncTimer, "%d:%02d", iMins, iSecs)

		// Bottom-Right: Custom Ammo & StatTrak Kills
		set_hudmessage(255, 180, 0, 0.78, 0.82, 0, 0.0, 0.4, 0.0, 0.0, -1)
		if (iWeapon == CSW_KNIFE || iWeapon == CSW_C4 || iWeapon == CSW_HEGRENADE || iWeapon == CSW_FLASHBANG || iWeapon == CSW_SMOKEGRENADE || iClip < 0)
			ShowSyncHudMsg(id, g_hSyncRight, "AMMO: -- / --^nStatTrak: %d", g_iKills[id])
		else
			ShowSyncHudMsg(id, g_hSyncRight, "AMMO: %d / %d^nStatTrak: %d", iClip, iBpAmmo, g_iKills[id])
	}
}
