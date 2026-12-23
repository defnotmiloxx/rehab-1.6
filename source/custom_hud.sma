#include <amxmodx>

#define HIDE_DEFAULT_HUD ((1<<1) | (1<<3) | (1<<4) | (1<<5))

new g_iKills[33]
new g_iArmor[33]
new g_iRoundTimeLeft = 0
new Float:g_fRoundStartTime = 0.0
new g_iMsgHideWeapon

new g_hSyncLeft, g_hSyncTimer, g_hSyncRight

public plugin_init()
{
	register_plugin("Custom HUD Simple", "4.2", "Custom")

	g_hSyncLeft  = CreateHudSyncObj()
	g_hSyncTimer = CreateHudSyncObj()
	g_hSyncRight = CreateHudSyncObj()

	g_iMsgHideWeapon = get_user_msgid("HideWeapon")
	register_message(g_iMsgHideWeapon, "Message_HideWeapon")
	set_msg_block(get_user_msgid("HintText"), BLOCK_SET)

	register_event("DeathMsg", "Event_DeathMsg", "a")
	register_event("Battery", "Event_Battery", "be")
	register_event("RoundTime", "Event_RoundTime", "bc")
	register_event("ResetHUD", "Event_ResetHUD", "be")

	register_clcmd("say /testhud", "Cmd_TestHud")

	set_task(1.0, "Task_DrawHud", 1001, _, _, "b")
}

public Cmd_TestHud(id)
{
	client_print(id, print_chat, "[HUD DEBUG] Alive: %d | HP: %d | AP: %d | Kills: %d", is_user_alive(id), get_user_health(id), g_iArmor[id], g_iKills[id])
	set_hudmessage(0, 255, 0, -1.0, 0.40, 0, 0.0, 5.0, 0.0, 0.0, -1)
	show_hudmessage(id, "TEST HUD CENTER SCREEN - WORKING!")
	return PLUGIN_HANDLED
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

	new players[32], num, id, iHp
	get_players(players, num, "ch")

	for (new i = 0; i < num; i++)
	{
		id = players[i]
		if (!is_user_alive(id))
			continue

		iHp = get_user_health(id)

		// Bottom-Left: HP & Armor (-1 lets SyncHud manage its own channel)
		set_hudmessage(0, 220, 255, 0.03, 0.85, 0, 0.0, 1.2, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncLeft, "HP: %d  |  AP: %d", iHp, g_iArmor[id])

		// Bottom-Center: Timer
		set_hudmessage(255, 255, 255, -1.0, 0.85, 0, 0.0, 1.2, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncTimer, "%d:%02d", iMins, iSecs)

		// Bottom-Right: StatTrak
		set_hudmessage(255, 180, 0, 0.80, 0.85, 0, 0.0, 1.2, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncRight, "StatTrak: %d", g_iKills[id])
	}
}
