#include <amxmodx>

// HideWeapon bitflags:
// (1<<1) = Flashlight
// (1<<3) = Health, Armor & Radar
// (1<<4) = Round Timer
// (1<<5) = Money
// (1<<0) is omitted so weapon switching and crosshair continue working normally.
#define HIDE_DEFAULT_HUD ((1<<1) | (1<<3) | (1<<4) | (1<<5))

new g_iKills[33]
new g_iArmor[33]
new g_iMsgHideWeapon

new g_hSyncHp, g_hSyncArmor, g_hSyncAmmo, g_hSyncStatTrak

public plugin_init()
{
	register_plugin("Custom Colored HUD", "6.1", "Custom")

	g_hSyncHp       = CreateHudSyncObj()
	g_hSyncArmor    = CreateHudSyncObj()
	g_hSyncAmmo     = CreateHudSyncObj()
	g_hSyncStatTrak = CreateHudSyncObj()

	g_iMsgHideWeapon = get_user_msgid("HideWeapon")
	register_message(g_iMsgHideWeapon, "Message_HideWeapon")

	register_event("DeathMsg", "Event_DeathMsg", "a")
	register_event("Battery", "Event_Battery", "be")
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
	}
}

public Event_Battery(id)
{
	g_iArmor[id] = read_data(1)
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
	new players[32], num, id, iHp, iWeapon, iClip, iBpAmmo
	get_players(players, num, "ch")

	for (new i = 0; i < num; i++)
	{
		id = players[i]
		if (!is_user_alive(id))
			continue

		iHp = get_user_health(id)
		iWeapon = get_user_weapon(id, iClip, iBpAmmo)

		// 1. Health -> RED (Bottom-Left, upper line)
		set_hudmessage(255, 45, 45, 0.03, 0.85, 0, 0.0, 0.4, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncHp, "HP: %d", iHp)

		// 2. Armor -> BLUE (Bottom-Left, lower line)
		set_hudmessage(40, 150, 255, 0.03, 0.89, 0, 0.0, 0.4, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncArmor, "AP: %d", g_iArmor[id])

		// 3. Ammo -> GREEN (Bottom-Right, upper line)
		set_hudmessage(50, 255, 90, 0.80, 0.81, 0, 0.0, 0.4, 0.0, 0.0, -1)
		if (iWeapon == CSW_KNIFE || iWeapon == CSW_C4 || iWeapon == CSW_HEGRENADE || iWeapon == CSW_FLASHBANG || iWeapon == CSW_SMOKEGRENADE || iClip < 0)
			ShowSyncHudMsg(id, g_hSyncAmmo, "AMMO: -- / --")
		else
			ShowSyncHudMsg(id, g_hSyncAmmo, "AMMO: %d / %d", iClip, iBpAmmo)

		// 4. StatTrak -> PURPLE (Bottom-Right, lower line)
		set_hudmessage(185, 70, 255, 0.80, 0.85, 0, 0.0, 0.4, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncStatTrak, "StatTrak: %d", g_iKills[id])
	}
}
