#include <amxmodx>

// Hides EVERYTHING default (Ammo, Crosshair, Flashlight, HP, Armor, Radar, Timer, Money)
// Keep only the Killfeed visible!
#define HIDE_ALL_DEFAULT ((1<<0) | (1<<1) | (1<<3) | (1<<4) | (1<<5))

new const g_szSlot1Weapons[][] = {
	"weapon_m4a1", "weapon_ak47", "weapon_awp", "weapon_aug", "weapon_sg552",
	"weapon_famas", "weapon_galil", "weapon_mp5navy", "weapon_p90", "weapon_ump45",
	"weapon_mac10", "weapon_tmp", "weapon_scout", "weapon_g3sg1", "weapon_sg550",
	"weapon_m3", "weapon_xm1014", "weapon_m249"
}

new const g_szSlot2Weapons[][] = {
	"weapon_deagle", "weapon_usp", "weapon_glock18", "weapon_p228", "weapon_elite", "weapon_fiveseven"
}

new const g_szSlot4Weapons[][] = {
	"weapon_hegrenade", "weapon_flashbang", "weapon_smokegrenade"
}

new g_iKills[33]
new g_iArmor[33]
new g_iLastWeapon[33]
new g_iCurrentWeapon[33]
new g_iMsgHideWeapon

new g_hSyncCrosshair, g_hSyncHp, g_hSyncArmor, g_hSyncRight

public plugin_init()
{
	register_plugin("Full Custom HUD + Crosshair + Switcher", "7.0", "Custom")

	g_hSyncCrosshair = CreateHudSyncObj()
	g_hSyncHp        = CreateHudSyncObj()
	g_hSyncArmor     = CreateHudSyncObj()
	g_hSyncRight     = CreateHudSyncObj()

	g_iMsgHideWeapon = get_user_msgid("HideWeapon")
	register_message(g_iMsgHideWeapon, "Message_HideWeapon")

	register_event("DeathMsg", "Event_DeathMsg", "a")
	register_event("Battery", "Event_Battery", "be")
	register_event("ResetHUD", "Event_ResetHUD", "be")
	register_event("CurWeapon", "Event_CurWeapon", "be", "1=1")

	// Server-side weapon switching (replaces client slot selection hidden by 1<<0)
	register_clcmd("slot1", "Cmd_Slot1")
	register_clcmd("slot2", "Cmd_Slot2")
	register_clcmd("slot3", "Cmd_Slot3")
	register_clcmd("slot4", "Cmd_Slot4")
	register_clcmd("slot5", "Cmd_Slot5")
	register_clcmd("lastinv", "Cmd_LastInv")
	register_clcmd("invnext", "Cmd_InvNext")
	register_clcmd("invprev", "Cmd_InvPrev")

	set_task(0.25, "Task_DrawHud", 1001, _, _, "b")
}

public client_connect(id)
{
	g_iKills[id] = 0
	g_iArmor[id] = 0
	g_iLastWeapon[id] = 0
	g_iCurrentWeapon[id] = 0
}

public Message_HideWeapon(iMsgId, iDest, id)
{
	if (is_user_alive(id))
		set_msg_arg_int(1, ARG_BYTE, get_msg_arg_int(1) | HIDE_ALL_DEFAULT)
	return PLUGIN_CONTINUE
}

public Event_ResetHUD(id)
{
	if (is_user_alive(id))
	{
		message_begin(MSG_ONE, g_iMsgHideWeapon, _, id)
		write_byte(HIDE_ALL_DEFAULT)
		message_end()
	}
}

public Event_CurWeapon(id)
{
	new iWpn = read_data(2)
	if (iWpn != g_iCurrentWeapon[id])
	{
		g_iLastWeapon[id] = g_iCurrentWeapon[id]
		g_iCurrentWeapon[id] = iWpn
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

// --- Weapon Switching Handlers ---
public Cmd_Slot1(id)
{
	if (!is_user_alive(id)) return PLUGIN_CONTINUE
	SwitchFromList(id, g_szSlot1Weapons, sizeof(g_szSlot1Weapons))
	return PLUGIN_HANDLED
}

public Cmd_Slot2(id)
{
	if (!is_user_alive(id)) return PLUGIN_CONTINUE
	SwitchFromList(id, g_szSlot2Weapons, sizeof(g_szSlot2Weapons))
	return PLUGIN_HANDLED
}

public Cmd_Slot3(id)
{
	if (!is_user_alive(id)) return PLUGIN_CONTINUE
	if (user_has_weapon(id, CSW_KNIFE))
		engclient_cmd(id, "weapon_knife")
	return PLUGIN_HANDLED
}

public Cmd_Slot4(id)
{
	if (!is_user_alive(id)) return PLUGIN_CONTINUE
	CycleGrenades(id)
	return PLUGIN_HANDLED
}

public Cmd_Slot5(id)
{
	if (!is_user_alive(id)) return PLUGIN_CONTINUE
	if (user_has_weapon(id, CSW_C4))
		engclient_cmd(id, "weapon_c4")
	return PLUGIN_HANDLED
}

public Cmd_LastInv(id)
{
	if (!is_user_alive(id)) return PLUGIN_CONTINUE
	if (g_iLastWeapon[id] && user_has_weapon(id, g_iLastWeapon[id]))
	{
		new szWpn[24]
		get_weaponname(g_iLastWeapon[id], szWpn, charsmax(szWpn))
		engclient_cmd(id, szWpn)
	}
	return PLUGIN_HANDLED
}

public Cmd_InvNext(id)
{
	if (!is_user_alive(id)) return PLUGIN_CONTINUE
	CycleAllWeapons(id, 1)
	return PLUGIN_HANDLED
}

public Cmd_InvPrev(id)
{
	if (!is_user_alive(id)) return PLUGIN_CONTINUE
	CycleAllWeapons(id, -1)
	return PLUGIN_HANDLED
}

SwitchFromList(id, const szList[][], iSize)
{
	new iWpnId, szWpn[24]
	for (new i = 0; i < iSize; i++)
	{
		copy(szWpn, charsmax(szWpn), szList[i])
		iWpnId = get_weaponid(szWpn)
		if (iWpnId && user_has_weapon(id, iWpnId))
		{
			engclient_cmd(id, szWpn)
			return
		}
	}
}

CycleGrenades(id)
{
	new iCur = get_user_weapon(id)
	new iStart = 0
	for (new i = 0; i < sizeof(g_szSlot4Weapons); i++)
	{
		if (get_weaponid(g_szSlot4Weapons[i]) == iCur)
		{
			iStart = i + 1
			break
		}
	}

	for (new i = 0; i < sizeof(g_szSlot4Weapons); i++)
	{
		new idx = (iStart + i) % sizeof(g_szSlot4Weapons)
		new iWpnId = get_weaponid(g_szSlot4Weapons[idx])
		if (iWpnId && user_has_weapon(id, iWpnId))
		{
			engclient_cmd(id, g_szSlot4Weapons[idx])
			return
		}
	}
}

CycleAllWeapons(id, iDir)
{
	new iWeapons[32], iNum
	get_user_weapons(id, iWeapons, iNum)
	if (iNum <= 1) return

	new iCur = get_user_weapon(id)
	new iCurIdx = 0
	for (new i = 0; i < iNum; i++)
	{
		if (iWeapons[i] == iCur)
		{
			iCurIdx = i
			break
		}
	}

	new iNextIdx = (iCurIdx + iDir + iNum) % iNum
	new szWpn[24]
	get_weaponname(iWeapons[iNextIdx], szWpn, charsmax(szWpn))
	engclient_cmd(id, szWpn)
}

// --- Custom HUD Rendering ---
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

		// Channel 1: Custom Center Crosshair (Bright Green)
		set_hudmessage(50, 255, 80, -1.0, -1.0, 0, 0.0, 0.4, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncCrosshair, "+")

		// Channel 2: Health -> RED (Bottom-Left, upper line)
		set_hudmessage(255, 45, 45, 0.03, 0.85, 0, 0.0, 0.4, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncHp, "HP: %d", iHp)

		// Channel 3: Armor -> BLUE (Bottom-Left, lower line)
		set_hudmessage(40, 150, 255, 0.03, 0.89, 0, 0.0, 0.4, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hSyncArmor, "AP: %d", g_iArmor[id])

		// Channel 4: Ammo + StatTrak -> PURPLE (Bottom-Right)
		set_hudmessage(185, 70, 255, 0.80, 0.85, 0, 0.0, 0.4, 0.0, 0.0, -1)
		if (iWeapon == CSW_KNIFE || iWeapon == CSW_C4 || iWeapon == CSW_HEGRENADE || iWeapon == CSW_FLASHBANG || iWeapon == CSW_SMOKEGRENADE || iClip < 0)
			ShowSyncHudMsg(id, g_hSyncRight, "AMMO: -- / --^nStatTrak: %d", g_iKills[id])
		else
			ShowSyncHudMsg(id, g_hSyncRight, "AMMO: %d / %d^nStatTrak: %d", iClip, iBpAmmo, g_iKills[id])
	}
}
