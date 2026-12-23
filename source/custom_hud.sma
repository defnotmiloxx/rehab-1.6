#include <amxmodx>
#include <cstrike>
#include <fun>
#include <hamsandwich>

// HideWeapon bitflags (NEVER include 1<<0, because 1<<0 disables weapon switching and hides the crosshair):
// (1<<1) = Flashlight
// (1<<3) = Health & Armor
// (1<<4) = Round Timer
// (1<<5) = Money
#define HIDE_DEFAULT_HUD ((1<<1) | (1<<3) | (1<<4) | (1<<5))

new g_iKills[33]
new g_iRoundTimeLeft = 0
new Float:g_fRoundStartTime = 0.0
new g_iMsgHideWeapon

new g_pLeftR, g_pLeftG, g_pLeftB, g_pLeftX, g_pLeftY
new g_pRightR, g_pRightG, g_pRightB, g_pRightX, g_pRightY
new g_pTimerR, g_pTimerG, g_pTimerB, g_pTimerX, g_pTimerY
new g_pLowHpR, g_pLowHpG, g_pLowHpB

public plugin_init()
{
	register_plugin("Custom HP/Armor/Ammo/Timer/StatTrak HUD", "2.2", "Custom")

	// Bottom-Left HUD (HP + Armor)
	g_pLeftR  = register_cvar("chud_left_r", "0")
	g_pLeftG  = register_cvar("chud_left_g", "220")
	g_pLeftB  = register_cvar("chud_left_b", "255")
	g_pLeftX  = register_cvar("chud_left_x", "0.02")
	g_pLeftY  = register_cvar("chud_left_y", "0.90")

	// Low HP Warning Color (HP <= 25)
	g_pLowHpR = register_cvar("chud_lowhp_r", "255")
	g_pLowHpG = register_cvar("chud_lowhp_g", "45")
	g_pLowHpB = register_cvar("chud_lowhp_b", "45")

	// Bottom-Right HUD (Ammo + StatTrak)
	g_pRightR = register_cvar("chud_right_r", "255")
	g_pRightG = register_cvar("chud_right_g", "180")
	g_pRightB = register_cvar("chud_right_b", "0")
	g_pRightX = register_cvar("chud_right_x", "0.78")
	g_pRightY = register_cvar("chud_right_y", "0.84")

	// Bottom-Center HUD (Round Timer)
	g_pTimerR = register_cvar("chud_timer_r", "255")
	g_pTimerG = register_cvar("chud_timer_g", "255")
	g_pTimerB = register_cvar("chud_timer_b", "255")
	g_pTimerX = register_cvar("chud_timer_x", "-1.0")
	g_pTimerY = register_cvar("chud_timer_y", "0.92")

	g_iMsgHideWeapon = get_user_msgid("HideWeapon")

	// Intercept HideWeapon so the engine doesn't reset our flags
	register_message(g_iMsgHideWeapon, "Message_HideWeapon")

	// Block default "Press the BUY key..." hint popups
	set_msg_block(get_user_msgid("HintText"), BLOCK_SET)

	register_event("DeathMsg", "Event_DeathMsg", "a")
	register_event("CurWeapon", "Event_UpdateHud", "be", "1=1")
	register_event("Health", "Event_UpdateHud", "be")
	register_event("Battery", "Event_UpdateHud", "be")
	register_event("AmmoX", "Event_UpdateHud", "be")
	register_event("Money", "Event_Money", "be")
	register_event("RoundTime", "Event_RoundTime", "bc")

	RegisterHam(Ham_Spawn, "player", "fw_PlayerSpawn_Post", 1)

	set_task(0.5, "Task_RefreshAllHuds", .flags = "b")
}

public client_connect(id)
{
	g_iKills[id] = 0
}

public Message_HideWeapon(iMsgId, iDest, id)
{
	if (is_user_alive(id))
		set_msg_arg_int(1, ARG_BYTE, get_msg_arg_int(1) | HIDE_DEFAULT_HUD)

	return PLUGIN_CONTINUE
}

public Event_RoundTime()
{
	g_iRoundTimeLeft = read_data(1)
	g_fRoundStartTime = get_gametime()
}

public fw_PlayerSpawn_Post(id)
{
	if (is_user_alive(id))
	{
		ForceHideHud(id)
		SyncMoneyStatTrak(id)
		RenderPlayerHud(id)
	}
}

public Event_Money(id)
{
	if (is_user_connected(id))
		SyncMoneyStatTrak(id)
}

public Event_UpdateHud(id)
{
	if (is_user_alive(id))
		RenderPlayerHud(id)
}

public Event_DeathMsg()
{
	new iKiller = read_data(1)
	new iVictim = read_data(2)

	if (!iKiller || iKiller == iVictim || !is_user_connected(iKiller))
		return

	if (get_user_team(iKiller) != get_user_team(iVictim))
	{
		g_iKills[iKiller]++
		SyncMoneyStatTrak(iKiller)
		if (is_user_alive(iKiller))
			RenderPlayerHud(iKiller)
	}
}

public Task_RefreshAllHuds()
{
	new players[32], num
	get_players(players, num, "ach")
	for (new i = 0; i < num; i++)
		RenderPlayerHud(players[i])
}

SyncMoneyStatTrak(id)
{
	if (cs_get_user_money(id) != g_iKills[id])
		cs_set_user_money(id, g_iKills[id], 0)
}

ForceHideHud(id)
{
	message_begin(MSG_ONE, g_iMsgHideWeapon, _, id)
	write_byte(HIDE_DEFAULT_HUD)
	message_end()
}

RenderPlayerHud(id)
{
	new iHealth = get_user_health(id)
	new CsArmorType:iArmorType
	new iArmor = cs_get_user_armor(id, iArmorType)

	// Channel 1 -> Bottom-Left: Health & Armor
	if (iHealth <= 25)
	{
		set_hudmessage(
			get_pcvar_num(g_pLowHpR),
			get_pcvar_num(g_pLowHpG),
			get_pcvar_num(g_pLowHpB),
			get_pcvar_float(g_pLeftX),
			get_pcvar_float(g_pLeftY),
			0, 0.0, 0.7, 0.0, 0.0, 1
		)
	}
	else
	{
		set_hudmessage(
			get_pcvar_num(g_pLeftR),
			get_pcvar_num(g_pLeftG),
			get_pcvar_num(g_pLeftB),
			get_pcvar_float(g_pLeftX),
			get_pcvar_float(g_pLeftY),
			0, 0.0, 0.7, 0.0, 0.0, 1
		)
	}

	new szArmorTag[12]
	copy(szArmorTag, charsmax(szArmorTag), (iArmorType == CS_ARMOR_VESTHELM) ? "AP+H" : "AP")
	show_hudmessage(id, "HP: %d  |  %s: %d", iHealth, szArmorTag, iArmor)

	// Channel 2 -> Bottom-Center: Round Timer
	new iRemaining = max(0, g_iRoundTimeLeft - floatround(get_gametime() - g_fRoundStartTime, floatround_floor))
	new iMins = iRemaining / 60
	new iSecs = iRemaining % 60

	set_hudmessage(
		get_pcvar_num(g_pTimerR),
		get_pcvar_num(g_pTimerG),
		get_pcvar_num(g_pTimerB),
		get_pcvar_float(g_pTimerX),
		get_pcvar_float(g_pTimerY),
		0, 0.0, 0.7, 0.0, 0.0, 2
	)
	show_hudmessage(id, "%d:%02d", iMins, iSecs)

	// Channel 3 -> Bottom-Right: Ammo & StatTrak Kills
	new iClip, iBpAmmo
	new iWeapon = get_user_weapon(id, iClip, iBpAmmo)

	set_hudmessage(
		get_pcvar_num(g_pRightR),
		get_pcvar_num(g_pRightG),
		get_pcvar_num(g_pRightB),
		get_pcvar_float(g_pRightX),
		get_pcvar_float(g_pRightY),
		0, 0.0, 0.7, 0.0, 0.0, 3
	)

	if (iWeapon == CSW_KNIFE || iWeapon == CSW_C4 || iWeapon == CSW_HEGRENADE || iWeapon == CSW_FLASHBANG || iWeapon == CSW_SMOKEGRENADE || iClip < 0)
	{
		show_hudmessage(id, "AMMO: -- / --^nStatTrak: %d", g_iKills[id])
	}
	else
	{
		show_hudmessage(id, "AMMO: %d / %d^nStatTrak: %d", iClip, iBpAmmo, g_iKills[id])
	}
}
