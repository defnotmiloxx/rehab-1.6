#include <amxmodx>
#include <cstrike>
#include <fun>
#include <fakemeta>
#include <hamsandwich>

native server_core_get_player_name(id, name[], len);
native server_core_get_player_auth_id(id, auth_id[], len);
native server_core_get_player_kills(id);
native server_core_get_player_deaths(id);
native server_core_get_player_session_time(id);

native rehab_hud_get_main(id);
native rehab_hud_toggle_main(id);
native rehab_hud_get_dmg(id);
native rehab_hud_toggle_dmg(id);
native rehab_hud_get_assists(id);

#define PLUGIN_NAME    "REHAB Unified Gameplay"
#define PLUGIN_VERSION "3.0.0"
#define PLUGIN_AUTHOR  "miloxx"

#define TASK_LOADOUT 1000

enum _:WeaponInfo
{
	Wpn_Name[20],
	Wpn_Entity[20],
	Wpn_Clip,
	Wpn_Ammo,
	Wpn_VModel[48],
	Wpn_PModel[48]
}
new const g_PrimaryList[][WeaponInfo] =
{
	{ "AK-47", "weapon_ak47",    30, 90,  "models/rehab/v_ak47.mdl", "models/rehab/p_ak47.mdl" },
	{ "M4A1",  "weapon_m4a1",    30, 90,  "models/rehab/v_m4a1.mdl", "models/rehab/p_m4a1.mdl" },
	{ "AWP",   "weapon_awp",     10, 30,  "models/rehab/v_awp.mdl",  "models/rehab/p_awp.mdl"  },
	{ "Scout", "weapon_scout",   10, 90,  "",                        ""                        },
	{ "MP5",   "weapon_mp5navy", 30, 120, "",                        ""                        }
};

new const g_SecondaryList[][WeaponInfo] =
{
	{ "Desert Eagle", "weapon_deagle",    7,  35,  "models/rehab/v_deagle.mdl", "models/rehab/p_deagle.mdl" },
	{ "Five-Seven",   "weapon_fiveseven", 20, 100, "",                          ""                          },
	{ "USP",          "weapon_usp",       12, 100, "",                          ""                          }
};

new const g_KnifeVModel[] = "models/rehab/v_knife.mdl";
new const g_KnifePModel[] = "models/rehab/p_knife.mdl";

new const g_BlockedBuyCmds[][] =
{
	"buyammo1", "buyammo2", "autobuy", "rebuy", "cl_autobuy", "cl_rebuy",
	"ak47", "m4a1", "awp", "scout", "mp5", "mp5navy", "deagle", "fiveseven", "usp",
	"primammo", "secammo", "vest", "vesthelm", "hegren", "flash", "sgren", "nvgs", "defuser"
};

new g_Primary[33];
new g_Secondary[33];
new bool:g_bCustomModels[33];
new g_pDeathFx;

public plugin_precache()
{
	for (new i = 0; i != sizeof(g_PrimaryList); i++)
	{
		PrecacheIfValid(g_PrimaryList[i][Wpn_VModel]);
		PrecacheIfValid(g_PrimaryList[i][Wpn_PModel]);
	}

	for (new i = 0; i != sizeof(g_SecondaryList); i++)
	{
		PrecacheIfValid(g_SecondaryList[i][Wpn_VModel]);
		PrecacheIfValid(g_SecondaryList[i][Wpn_PModel]);
	}

	PrecacheIfValid(g_KnifeVModel);
	PrecacheIfValid(g_KnifePModel);
}

public plugin_init()
{
	register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);

	register_clcmd("rehab_menu", "Cmd_MainMenu");
	register_clcmd("spray", "Cmd_MainMenu");
	register_clcmd("buy", "Cmd_WeaponMenu");
	register_clcmd("buyequip", "Cmd_WeaponMenu");

	for (new i = 0; i != sizeof(g_BlockedBuyCmds); i++)
		register_clcmd(g_BlockedBuyCmds[i], "Cmd_BlockBuy");

	g_pDeathFx = register_cvar("gc_kp_enable", "1");

	RegisterHam(Ham_Spawn, "player", "fw_PlayerSpawn_Post", 1);
	RegisterHam(Ham_Killed, "player", "fw_PlayerKilled_Post", 1);

	for (new i = 0; i != sizeof(g_PrimaryList); i++)
		RegisterHam(Ham_Item_Deploy, g_PrimaryList[i][Wpn_Entity], "fw_WeaponDeploy_Post", 1);

	for (new i = 0; i != sizeof(g_SecondaryList); i++)
		RegisterHam(Ham_Item_Deploy, g_SecondaryList[i][Wpn_Entity], "fw_WeaponDeploy_Post", 1);

	RegisterHam(Ham_Item_Deploy, "weapon_knife", "fw_WeaponDeploy_Post", 1);
}

public client_putinserver(id)
{
	g_Primary[id] = 0;
	g_Secondary[id] = 0;
	g_bCustomModels[id] = true;
}

public client_disconnected(id)
{
	remove_task(TASK_LOADOUT + id);
}

public client_impulse(id, impulse)
{
	if (impulse == 201 && is_user_alive(id))
	{
		ShowMainMenu(id);
		return PLUGIN_HANDLED;
	}
	return PLUGIN_CONTINUE;
}

public fw_PlayerSpawn_Post(id)
{
	if (!is_user_alive(id))
		return;

	remove_task(TASK_LOADOUT + id);
	set_task(0.5, "Task_ApplyLoadout", TASK_LOADOUT + id);
}

public Task_ApplyLoadout(taskid)
{
	GivePlayerLoadout(taskid - TASK_LOADOUT);
}

GivePlayerLoadout(id)
{
	if (!is_user_alive(id))
		return;

	new bool:bHadC4 = bool:user_has_weapon(id, CSW_C4);
	strip_user_weapons(id);

	give_item(id, "weapon_knife");

	new p = g_Primary[id];
	GiveWeaponWithAmmo(id, g_PrimaryList[p][Wpn_Entity], g_PrimaryList[p][Wpn_Clip], g_PrimaryList[p][Wpn_Ammo]);

	new s = g_Secondary[id];
	GiveWeaponWithAmmo(id, g_SecondaryList[s][Wpn_Entity], g_SecondaryList[s][Wpn_Clip], g_SecondaryList[s][Wpn_Ammo]);

	if (bHadC4)
		give_item(id, "weapon_c4");

	cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM);
	give_item(id, "weapon_hegrenade");
	give_item(id, "weapon_flashbang");

	client_print(id, print_center, "KEZDOFELSZERELES KIOSZTVA");
}

GiveWeaponWithAmmo(id, const szWeapon[], iClip, iAmmo)
{
	new iEnt = give_item(id, szWeapon);
	if (iEnt > 0)
		cs_set_weapon_ammo(iEnt, iClip);

	new iWpnId = get_weaponid(szWeapon);
	if (iWpnId > 0)
		cs_set_user_bpammo(id, iWpnId, iAmmo);
}

public fw_PlayerKilled_Post(victim, attacker, shouldgib)
{
	if (!get_pcvar_num(g_pDeathFx))
		return HAM_IGNORED;

	if (!is_user_connected(attacker) || !is_user_connected(victim) || attacker == victim || !attacker)
		return HAM_IGNORED;

	static Float:fOrigin[3];
	pev(victim, pev_origin, fOrigin);

	engfunc(EngFunc_MessageBegin, MSG_PVS, SVC_TEMPENTITY, fOrigin, 0);
	write_byte(TE_IMPLOSION);
	engfunc(EngFunc_WriteCoord, fOrigin[0]);
	engfunc(EngFunc_WriteCoord, fOrigin[1]);
	engfunc(EngFunc_WriteCoord, fOrigin[2]);
	write_byte(200);
	write_byte(100);
	write_byte(5);
	message_end();

	engfunc(EngFunc_MessageBegin, MSG_PVS, SVC_TEMPENTITY, fOrigin, 0);
	write_byte(TE_PARTICLEBURST);
	engfunc(EngFunc_WriteCoord, fOrigin[0]);
	engfunc(EngFunc_WriteCoord, fOrigin[1]);
	engfunc(EngFunc_WriteCoord, fOrigin[2]);
	write_short(50);
	write_byte(72);
	write_byte(6);
	message_end();

	return HAM_IGNORED;
}
public fw_WeaponDeploy_Post(iEnt)
{
	if (!pev_valid(iEnt))
		return;

	new id = get_pdata_cbase(iEnt, 41, 4);
	if (!is_user_alive(id) || !g_bCustomModels[id])
		return;

	new iWpnId = cs_get_weapon_id(iEnt);

	if (iWpnId == CSW_KNIFE)
	{
		ApplyModelsIfValid(id, g_KnifeVModel, g_KnifePModel);
		return;
	}

	for (new i = 0; i != sizeof(g_PrimaryList); i++)
	{
		if (get_weaponid(g_PrimaryList[i][Wpn_Entity]) == iWpnId)
		{
			ApplyModelsIfValid(id, g_PrimaryList[i][Wpn_VModel], g_PrimaryList[i][Wpn_PModel]);
			return;
		}
	}

	for (new i = 0; i != sizeof(g_SecondaryList); i++)
	{
		if (get_weaponid(g_SecondaryList[i][Wpn_Entity]) == iWpnId)
		{
			ApplyModelsIfValid(id, g_SecondaryList[i][Wpn_VModel], g_SecondaryList[i][Wpn_PModel]);
			return;
		}
	}
}

PrecacheIfValid(const szModel[])
{
	if (szModel[0] && file_exists(szModel))
		precache_model(szModel);
}

ApplyModelsIfValid(id, const szVModel[], const szPModel[])
{
	if (szVModel[0] && file_exists(szVModel))
		set_pev(id, pev_viewmodel2, szVModel);

	if (szPModel[0] && file_exists(szPModel))
		set_pev(id, pev_weaponmodel2, szPModel);
}

public Cmd_MainMenu(id)
{
	if (is_user_connected(id))
		ShowMainMenu(id);
	return PLUGIN_HANDLED;
}

public Cmd_WeaponMenu(id)
{
	if (is_user_connected(id))
		ShowWeaponMenu(id);
	return PLUGIN_HANDLED;
}

ShowMainMenu(id)
{
	new menu = menu_create("\rR E H A B \w| \r M E N U", "MainMenu_Handler");

	menu_additem(menu, "\y[Fegyvervalaszto]", "weapons");
	menu_additem(menu, "\y[Jatekosinfo]", "profile");
	menu_additem(menu, "\y[Statisztikak]", "stats");
	menu_additem(menu, "\y[Beallitasok]^n", "settings");
	menu_additem(menu, "\rKilepes", "exit");

	menu_setprop(menu, MPROP_PERPAGE, 0);
	menu_display(id, menu);
}

public MainMenu_Handler(id, menu, item)
{
	if (item != MENU_EXIT)
	{
		new szInfo[16];
		menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo));

		if (equal(szInfo, "weapons"))
			ShowWeaponMenu(id);
		else if (equal(szInfo, "profile"))
			ShowProfileMenu(id);
		else if (equal(szInfo, "stats"))
			ShowStatsMenu(id);
		else if (equal(szInfo, "settings"))
			ShowSettingsMenu(id);
	}

	menu_destroy(menu);
	return PLUGIN_HANDLED;
}

ShowProfileMenu(id)
{
	new szName[32], szAuth[35], szLine[96];
	server_core_get_player_name(id, szName, charsmax(szName));
	server_core_get_player_auth_id(id, szAuth, charsmax(szAuth));

	new iSess = server_core_get_player_session_time(id);
	new menu = menu_create("\rR E H A B \w| \r I N F O", "SubMenuBack_Handler");

	formatex(szLine, charsmax(szLine), "\wNev: \y%s", szName[0] ? szName : "Ismeretlen");
	menu_additem(menu, szLine, "back");

	formatex(szLine, charsmax(szLine), "\wAzonosito: \y%s", szAuth[0] ? szAuth : "Nincs");
	menu_additem(menu, szLine, "back");

	formatex(szLine, charsmax(szLine), "\wJatekido (most): \y%d perc %d mp^n", iSess / 60, iSess % 60);
	menu_additem(menu, szLine, "back");

	menu_additem(menu, "\rVissza", "back");

	menu_setprop(menu, MPROP_PERPAGE, 0);
	menu_display(id, menu);
}

ShowStatsMenu(id)
{
	new iKills = server_core_get_player_kills(id);
	new iDeaths = server_core_get_player_deaths(id);
	new iAssists = rehab_hud_get_assists(id);
	new Float:fKD = iDeaths > 0 ? float(iKills) / float(iDeaths) : float(iKills);

	new szLine[96];
	new menu = menu_create("\rR E H A B \w| \r S T A T", "SubMenuBack_Handler");

	formatex(szLine, charsmax(szLine), "\wOlesek: \y%d", iKills);
	menu_additem(menu, szLine, "back");

	formatex(szLine, charsmax(szLine), "\wHalalok: \y%d", iDeaths);
	menu_additem(menu, szLine, "back");

	formatex(szLine, charsmax(szLine), "\wAsszisztok: \y%d", iAssists);
	menu_additem(menu, szLine, "back");

	formatex(szLine, charsmax(szLine), "\wK/D Arany: \y%.2f^n", fKD);
	menu_additem(menu, szLine, "back");

	menu_additem(menu, "\rVissza", "back");

	menu_setprop(menu, MPROP_PERPAGE, 0);
	menu_display(id, menu);
}

public SubMenuBack_Handler(id, menu, item)
{
	menu_destroy(menu);
	if (item != MENU_EXIT)
		ShowMainMenu(id);
	return PLUGIN_HANDLED;
}

ShowSettingsMenu(id)
{
	new menu = menu_create("\rR E H A B \w| \r B E A L L I T A S", "Settings_Handler");

	menu_additem(menu, fmt("\wEgyedi HUD: %s", rehab_hud_get_main(id) ? "\y[BE]" : "\r[KI]"), "hud");
	menu_additem(menu, fmt("\wSebzes kijelzo: %s", rehab_hud_get_dmg(id) ? "\y[BE]" : "\r[KI]"), "dmg");
	menu_additem(menu, fmt("\wEgyedi fegyver skinek: %s^n", g_bCustomModels[id] ? "\y[BE]" : "\r[KI]"), "models");
	menu_additem(menu, "\rVissza", "back");

	menu_setprop(menu, MPROP_PERPAGE, 0);
	menu_display(id, menu);
}

public Settings_Handler(id, menu, item)
{
	if (item != MENU_EXIT)
	{
		new szInfo[16];
		menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo));

		if (equal(szInfo, "hud"))
			rehab_hud_toggle_main(id);
		else if (equal(szInfo, "dmg"))
			rehab_hud_toggle_dmg(id);
		else if (equal(szInfo, "models"))
			g_bCustomModels[id] = !g_bCustomModels[id];
		else if (equal(szInfo, "back"))
		{
			menu_destroy(menu);
			ShowMainMenu(id);
			return PLUGIN_HANDLED;
		}

		menu_destroy(menu);
		ShowSettingsMenu(id);
		return PLUGIN_HANDLED;
	}

	menu_destroy(menu);
	return PLUGIN_HANDLED;
}

ShowWeaponMenu(id)
{
	new menu = menu_create("\rR E H A B \w| \r F E G Y V E R", "WeaponMenu_Handler");

	menu_additem(menu, "\w Elsodleges Fegyver", "primary");
	menu_additem(menu, "\w Masodlagos Fegyver", "secondary");
	menu_additem(menu, "\y Mentes^n", "apply");
	menu_additem(menu, "\r Vissza", "back");

	menu_setprop(menu, MPROP_PERPAGE, 0);
	menu_display(id, menu);
}

public WeaponMenu_Handler(id, menu, item)
{
	if (item != MENU_EXIT)
	{
		new szInfo[16];
		menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo));

		if (equal(szInfo, "primary"))
			ShowWeaponSelectMenu(id, true);
		else if (equal(szInfo, "secondary"))
			ShowWeaponSelectMenu(id, false);
		else if (equal(szInfo, "apply"))
		{
			if (is_user_alive(id))
			{
				GivePlayerLoadout(id);
				client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Felszereles frissitve!");
			}
			else
				client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Eletben kell lenned a felszereleshez.");
		}
		else if (equal(szInfo, "back"))
			ShowMainMenu(id);
	}

	menu_destroy(menu);
	return PLUGIN_HANDLED;
}

ShowWeaponSelectMenu(id, bool:bPrimary)
{
	new menu = menu_create(
		bPrimary ? "\rR E H A B \w| \r E L S O D L E G E S" : "\rR E H A B \w| \r M A S O D L A G O S",
		bPrimary ? "Primary_Handler" : "Secondary_Handler"
	);
	new iMax = bPrimary ? sizeof(g_PrimaryList) : sizeof(g_SecondaryList);
	new iSelected = bPrimary ? g_Primary[id] : g_Secondary[id];

	new szItem[64], szInfo[4];
	for (new i = 0; i != iMax; i++)
	{
		if (iSelected == i)
			formatex(szItem, charsmax(szItem), "\y%s \r[Kivalasztva]", bPrimary ? g_PrimaryList[i][Wpn_Name] : g_SecondaryList[i][Wpn_Name]);
		else
			formatex(szItem, charsmax(szItem), "\w%s", bPrimary ? g_PrimaryList[i][Wpn_Name] : g_SecondaryList[i][Wpn_Name]);

		num_to_str(i, szInfo, charsmax(szInfo));
		menu_additem(menu, szItem, szInfo);
	}

	menu_additem(menu, "^n\rVissza", "back");
	menu_setprop(menu, MPROP_PERPAGE, 0);
	menu_display(id, menu);
}

public Primary_Handler(id, menu, item)
{
	HandleWeaponSelect(id, menu, item, true);
	return PLUGIN_HANDLED;
}

public Secondary_Handler(id, menu, item)
{
	HandleWeaponSelect(id, menu, item, false);
	return PLUGIN_HANDLED;
}

HandleWeaponSelect(id, menu, item, bool:bPrimary)
{
	if (item != MENU_EXIT)
	{
		new szInfo[8];
		menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo));

		if (equal(szInfo, "back"))
		{
			menu_destroy(menu);
			ShowWeaponMenu(id);
			return;
		}

		new iSel = str_to_num(szInfo);
		new iMax = bPrimary ? sizeof(g_PrimaryList) : sizeof(g_SecondaryList);

		if (0 <= iSel && iSel != iMax)
		{
			if (bPrimary)
			{
				g_Primary[id] = iSel;
				client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Elsodleges: ^4%s", g_PrimaryList[iSel][Wpn_Name]);
			}
			else
			{
				g_Secondary[id] = iSel;
				client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Masodlagos: ^4%s", g_SecondaryList[iSel][Wpn_Name]);
			}

			if (is_user_alive(id))
				GivePlayerLoadout(id);
		}

		menu_destroy(menu);
		ShowWeaponSelectMenu(id, bPrimary);
		return;
	}

	menu_destroy(menu);
}

public Cmd_BlockBuy(id)
{
	return PLUGIN_HANDLED;
}
