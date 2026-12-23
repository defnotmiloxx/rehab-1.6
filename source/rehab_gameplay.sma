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
native server_core_get_player_playtime(id, request_id = 0);

native rehab_get_xp(id);
native rehab_get_level(id);
native rehab_get_cases(id);
native rehab_add_cases(id, amount);
native rehab_has_skin(id, skin_id);
native rehab_unlock_skin(id, skin_id);
native rehab_get_equipped_skin(id, slot);
native rehab_set_equipped_skin(id, slot, skin_id);

native rehab_hud_get_main(id);
native rehab_hud_toggle_main(id);
native rehab_hud_get_dmg(id);
native rehab_hud_toggle_dmg(id);
native rehab_hud_get_assists(id);

#define PLUGIN_NAME    "REHAB Unified Gameplay"
#define PLUGIN_VERSION "4.0.0"
#define PLUGIN_AUTHOR  "miloxx"

#define TASK_LOADOUT   1000
#define TASK_CASE_ROLL 2000

// ==========================================
// EQUIP SLOTS & SKIN REGISTRY
// Custom folders: models/rehab/<weapon>/v_... & p_...
// ==========================================

enum
{
	SLOT_AK47 = 0,
	SLOT_M4A1,
	SLOT_AWP,
	SLOT_DEAGLE,
	SLOT_KNIFE,
	MAX_SLOTS
}

enum
{
	RARITY_COMMON = 0,
	RARITY_RARE,
	RARITY_EPIC,
	RARITY_LEGENDARY
}

enum _:SkinData
{
	Skin_Slot,
	Skin_Rarity,
	Skin_Name[28],
	Skin_VModel[56],
	Skin_PModel[56]
}

// Skin IDs match array index (0..9)
new const g_SkinList[][SkinData] =
{
	{ SLOT_AK47,   RARITY_COMMON,    "AK-47 | Safari Mesh",    "models/rehab/ak47/v_safari.mdl",     "models/rehab/ak47/p_safari.mdl"     },
	{ SLOT_AK47,   RARITY_RARE,      "AK-47 | Redline",        "models/rehab/ak47/v_redline.mdl",    "models/rehab/ak47/p_redline.mdl"    },
	{ SLOT_AK47,   RARITY_LEGENDARY, "AK-47 | Fire Serpent",   "models/rehab/ak47/v_serpent.mdl",    "models/rehab/ak47/p_serpent.mdl"    },
	{ SLOT_M4A1,   RARITY_COMMON,    "M4A1 | Urban DDPAT",     "models/rehab/m4a1/v_urban.mdl",      "models/rehab/m4a1/p_urban.mdl"      },
	{ SLOT_M4A1,   RARITY_EPIC,      "M4A1 | Hyper Beast",     "models/rehab/m4a1/v_hyperbeast.mdl", "models/rehab/m4a1/p_hyperbeast.mdl" },
	{ SLOT_AWP,    RARITY_RARE,      "AWP | Asiimov",          "models/rehab/awp/v_asiimov.mdl",     "models/rehab/awp/p_asiimov.mdl"     },
	{ SLOT_AWP,    RARITY_LEGENDARY, "AWP | Dragon Lore",      "models/rehab/awp/v_dlore.mdl",       "models/rehab/awp/p_dlore.mdl"       },
	{ SLOT_DEAGLE, RARITY_RARE,      "Deagle | Blaze",         "models/rehab/deagle/v_blaze.mdl",    "models/rehab/deagle/p_blaze.mdl"    },
	{ SLOT_KNIFE,  RARITY_EPIC,      "Karambit | Fade",        "models/rehab/knife/v_karambit.mdl",  "models/rehab/knife/p_karambit.mdl"  },
	{ SLOT_KNIFE,  RARITY_LEGENDARY, "M9 Bayonet | Doppler",   "models/rehab/knife/v_m9doppler.mdl", "models/rehab/knife/p_m9doppler.mdl" }
};

new const g_szSlotNames[MAX_SLOTS][] =
{
	"AK-47",
	"M4A1",
	"AWP",
	"Desert Eagle",
	"Knife"
};

new const g_szRarityTags[][] =
{
	"\w[Common]",
	"\y[Rare]",
	"\r[Epic]",
	"\r[LEGENDARY]"
};

// ==========================================
// WEAPON LOADOUT CONFIGURATION
// ==========================================

enum _:WeaponInfo
{
	Wpn_Name[20],
	Wpn_Entity[20],
	Wpn_Clip,
	Wpn_Ammo
}

new const g_PrimaryList[][WeaponInfo] =
{
	{ "AK-47", "weapon_ak47",    30, 90  },
	{ "M4A1",  "weapon_m4a1",    30, 90  },
	{ "AWP",   "weapon_awp",     10, 30  },
	{ "Scout", "weapon_scout",   10, 90  },
	{ "MP5",   "weapon_mp5navy", 30, 120 }
};

new const g_SecondaryList[][WeaponInfo] =
{
	{ "Desert Eagle", "weapon_deagle",    7,  35  },
	{ "Five-Seven",   "weapon_fiveseven", 20, 100 },
	{ "USP",          "weapon_usp",       12, 100 }
};

new const g_BlockedBuyCmds[][] =
{
	"buyammo1", "buyammo2", "autobuy", "rebuy", "cl_autobuy", "cl_rebuy",
	"ak47", "m4a1", "awp", "scout", "mp5", "mp5navy", "deagle", "fiveseven", "usp",
	"primammo", "secammo", "vest", "vesthelm", "hegren", "flash", "sgren", "nvgs", "defuser"
};

new g_Primary[33];
new g_Secondary[33];
new bool:g_bCustomModels[33];
new bool:g_bOpeningCase[33];
new g_iRollStep[33];
new g_iWonSkin[33];
new g_iSelectedSlot[33];
new g_pDeathFx;
// ==========================================
// PRECACHE & INIT
// ==========================================

public plugin_precache()
{
	for (new i = 0; i != sizeof(g_SkinList); i++)
	{
		PrecacheIfValid(g_SkinList[i][Skin_VModel]);
		PrecacheIfValid(g_SkinList[i][Skin_PModel]);
	}
}

public plugin_init()
{
	register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);

	register_clcmd("rehab_menu", "Cmd_MainMenu");
	register_clcmd("spray", "Cmd_MainMenu");
	register_clcmd("say /menu", "Cmd_MainMenu");
	register_clcmd("buy", "Cmd_WeaponMenu");
	register_clcmd("buyequip", "Cmd_WeaponMenu");

	for (new i = 0; i != sizeof(g_BlockedBuyCmds); i++)
		register_clcmd(g_BlockedBuyCmds[i], "Cmd_BlockBuy");

	g_pDeathFx = register_cvar("gc_kp_enable", "1");

	RegisterHam(Ham_Spawn, "player", "fw_PlayerSpawn_Post", 1);
	RegisterHam(Ham_Killed, "player", "fw_PlayerKilled_Post", 1);

	RegisterHam(Ham_Item_Deploy, "weapon_ak47", "fw_WeaponDeploy_Post", 1);
	RegisterHam(Ham_Item_Deploy, "weapon_m4a1", "fw_WeaponDeploy_Post", 1);
	RegisterHam(Ham_Item_Deploy, "weapon_awp", "fw_WeaponDeploy_Post", 1);
	RegisterHam(Ham_Item_Deploy, "weapon_deagle", "fw_WeaponDeploy_Post", 1);
	RegisterHam(Ham_Item_Deploy, "weapon_knife", "fw_WeaponDeploy_Post", 1);
}

public client_putinserver(id)
{
	g_Primary[id] = 0;
	g_Secondary[id] = 0;
	g_bCustomModels[id] = true;
	g_bOpeningCase[id] = false;
	g_iSelectedSlot[id] = 0;
}

public client_disconnected(id)
{
	remove_task(TASK_LOADOUT + id);
	remove_task(TASK_CASE_ROLL + id);
	g_bOpeningCase[id] = false;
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

// ==========================================
// SPAWN LOADOUT & DEATH PARTICLES
// ==========================================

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

// ==========================================
// EQUIPPED SKIN DEPLOYMENT
// ==========================================

public fw_WeaponDeploy_Post(iEnt)
{
	if (!pev_valid(iEnt))
		return;

	new id = get_pdata_cbase(iEnt, 41, 4);
	if (!is_user_alive(id) || !g_bCustomModels[id])
		return;

	new iSlot = GetWeaponSlot(cs_get_weapon_id(iEnt));
	if (iSlot == -1)
		return;

	new iSkinId = rehab_get_equipped_skin(id, iSlot);
	if (iSkinId == -1 || iSkinId >= sizeof(g_SkinList))
		return;

	if (!rehab_has_skin(id, iSkinId))
		return;

	ApplyModelsIfValid(id, g_SkinList[iSkinId][Skin_VModel], g_SkinList[iSkinId][Skin_PModel]);
}

GetWeaponSlot(iWpnId)
{
	switch (iWpnId)
	{
		case CSW_AK47:   return SLOT_AK47;
		case CSW_M4A1:   return SLOT_M4A1;
		case CSW_AWP:    return SLOT_AWP;
		case CSW_DEAGLE: return SLOT_DEAGLE;
		case CSW_KNIFE:  return SLOT_KNIFE;
	}
	return -1;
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

// ==========================================
// ANIMATED CASE OPENING
// ==========================================

StartCaseOpen(id)
{
	if (g_bOpeningCase[id])
	{
		client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Mar nyitsz egy ladat!");
		return;
	}

	if (rehab_get_cases(id) == 0)
	{
		client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Nincs egyetlen ladad sem! Szerezz olesekkel vagy szintlépéssel.");
		return;
	}

	rehab_add_cases(id, -1);
	g_bOpeningCase[id] = true;
	g_iRollStep[id] = 0;
	g_iWonSkin[id] = RollRandomSkin();

	set_task(0.15, "Task_RollCase", TASK_CASE_ROLL + id, _, _, "a", 16);
}

RollRandomSkin()
{
	// Weighted rarity: 50% Common, 30% Rare, 15% Epic, 5% Legendary
	new iRoll = random(100);
	new iTargetRarity = RARITY_COMMON;

	if (iRoll >= 95) iTargetRarity = RARITY_LEGENDARY;
	else if (iRoll >= 80) iTargetRarity = RARITY_EPIC;
	else if (iRoll >= 50) iTargetRarity = RARITY_RARE;

	new iPool[sizeof(g_SkinList)], iCount = 0;
	for (new i = 0; i != sizeof(g_SkinList); i++)
	{
		if (g_SkinList[i][Skin_Rarity] == iTargetRarity)
			iPool[iCount++] = i;
	}

	if (iCount == 0)
		return random(sizeof(g_SkinList));

	return iPool[random(iCount)];
}

public Task_RollCase(taskid)
{
	new id = taskid - TASK_CASE_ROLL;
	if (!is_user_connected(id))
	{
		g_bOpeningCase[id] = false;
		return;
	}

	g_iRollStep[id]++;
	if (16 > g_iRollStep[id])
	{
		new iFake = random(sizeof(g_SkinList));
		client_print(id, print_center, "[ LADANYITAS... ]^n>> %s <<", g_SkinList[iFake][Skin_Name]);
		client_cmd(id, "spk buttons/blip1");
		return;
	}

	g_bOpeningCase[id] = false;
	new iWon = g_iWonSkin[id];
	new bool:bDuplicate = bool:rehab_has_skin(id, iWon);

	rehab_unlock_skin(id, iWon);

	new szName[32];
	server_core_get_player_name(id, szName, charsmax(szName));

	client_print(id, print_center, "[ NYEREMENY! ]^n%s", g_SkinList[iWon][Skin_Name]);
	client_cmd(id, "spk fvox/bell");

	if (bDuplicate)
	{
		client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Kinyitottad: ^4%s ^1(Mar megvolt a raktaradban!)", g_SkinList[iWon][Skin_Name]);
	}
	else
	{
		client_print_color(0, id, "^1[^4REHAB^1] ^3%s ^1kinyitott egy ladabol: ^4%s^1!", szName, g_SkinList[iWon][Skin_Name]);
	}
}

// ==========================================
// REHAB MENUS
// ==========================================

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
	new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r M E N U", "MainMenu_Handler");

	menu_additem(menu, "\y[Fegyvervalaszto]", "weapons");
	menu_additem(menu, fmt("\y[Ladanyitas] \w(%d db)", rehab_get_cases(id)), "case");
	menu_additem(menu, "\y[Raktar / Skinek]", "inventory");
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
		else if (equal(szInfo, "case"))
			StartCaseOpen(id);
		else if (equal(szInfo, "inventory"))
			ShowInventorySlotsMenu(id);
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

// ==========================================
// SKIN INVENTORY & EQUIP MENU
// ==========================================

ShowInventorySlotsMenu(id)
{
	new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r R A K T A R", "InvSlots_Handler");
	new szItem[64], szInfo[4];

	for (new i = 0; i != MAX_SLOTS; i++)
	{
		new iEq = rehab_get_equipped_skin(id, i);
		if (iEq >= 0 && sizeof(g_SkinList) > iEq)
			formatex(szItem, charsmax(szItem), "\w%s \y[%s]", g_szSlotNames[i], g_SkinList[iEq][Skin_Name]);
		else
			formatex(szItem, charsmax(szItem), "\w%s \d[Alap]", g_szSlotNames[i]);

		num_to_str(i, szInfo, charsmax(szInfo));
		menu_additem(menu, szItem, szInfo);
	}

	menu_additem(menu, "^n\rVissza", "back");
	menu_setprop(menu, MPROP_PERPAGE, 0);
	menu_display(id, menu);
}

public InvSlots_Handler(id, menu, item)
{
	if (item != MENU_EXIT)
	{
		new szInfo[8];
		menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo));
		menu_destroy(menu);

		if (equal(szInfo, "back"))
		{
			ShowMainMenu(id);
			return PLUGIN_HANDLED;
		}

		new iSlot = str_to_num(szInfo);
		if (iSlot >= 0 && MAX_SLOTS > iSlot)
		{
			g_iSelectedSlot[id] = iSlot;
			ShowSlotSkinsMenu(id, iSlot);
		}
		return PLUGIN_HANDLED;
	}

	menu_destroy(menu);
	return PLUGIN_HANDLED;
}

ShowSlotSkinsMenu(id, iSlot)
{
	new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r S K I N E K", "SlotSkins_Handler");
	new iEq = rehab_get_equipped_skin(id, iSlot);

	menu_additem(menu, iEq == -1 ? "\yAlapertelmezett \r[Felszerelve]" : "\wAlapertelmezett", "-1");

	new szItem[80], szInfo[8];
	for (new i = 0; i != sizeof(g_SkinList); i++)
	{
		if (g_SkinList[i][Skin_Slot] != iSlot)
			continue;

		if (rehab_has_skin(id, i))
		{
			if (iEq == i)
				formatex(szItem, charsmax(szItem), "%s \y%s \r[Felszerelve]", g_szRarityTags[g_SkinList[i][Skin_Rarity]], g_SkinList[i][Skin_Name]);
			else
				formatex(szItem, charsmax(szItem), "%s \w%s", g_szRarityTags[g_SkinList[i][Skin_Rarity]], g_SkinList[i][Skin_Name]);
		}
		else
		{
			formatex(szItem, charsmax(szItem), "\d%s [Zarolva]", g_SkinList[i][Skin_Name]);
		}

		num_to_str(i, szInfo, charsmax(szInfo));
		menu_additem(menu, szItem, szInfo);
	}

	menu_additem(menu, "^n\rVissza", "back");
	menu_setprop(menu, MPROP_PERPAGE, 0);
	menu_display(id, menu);
}

public SlotSkins_Handler(id, menu, item)
{
	if (item != MENU_EXIT)
	{
		new szInfo[8];
		menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo));
		menu_destroy(menu);

		if (equal(szInfo, "back"))
		{
			ShowInventorySlotsMenu(id);
			return PLUGIN_HANDLED;
		}

		new iSlot = g_iSelectedSlot[id];
		new iSkin = str_to_num(szInfo);

		if (iSkin == -1)
		{
			rehab_set_equipped_skin(id, iSlot, -1);
			client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Alapertelmezett skin beallitva.");
		}
		else if (iSkin >= 0 && sizeof(g_SkinList) > iSkin)
		{
			if (!rehab_has_skin(id, iSkin))
			{
				client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Ezt a skint meg nem nyitottad ki ladabol!");
			}
			else
			{
				rehab_set_equipped_skin(id, iSlot, iSkin);
				client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Felszerelve: ^4%s", g_SkinList[iSkin][Skin_Name]);
			}
		}

		ShowSlotSkinsMenu(id, iSlot);
		return PLUGIN_HANDLED;
	}

	menu_destroy(menu);
	return PLUGIN_HANDLED;
}

// ==========================================
// PROFILE, STATS, SETTINGS & WEAPON MENUS
// ==========================================

ShowProfileMenu(id)
{
	new szName[32], szAuth[35], szLine[96];
	server_core_get_player_name(id, szName, charsmax(szName));
	server_core_get_player_auth_id(id, szAuth, charsmax(szAuth));

	new iSess = server_core_get_player_session_time(id);
	new iTotal = server_core_get_player_playtime(id, 0);
	new iLv = rehab_get_level(id);
	new iXp = rehab_get_xp(id);

	new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r I N F O", "SubMenuBack_Handler");

	formatex(szLine, charsmax(szLine), "\wNev: \y%s", szName[0] ? szName : "Ismeretlen");
	menu_additem(menu, szLine, "back");

	formatex(szLine, charsmax(szLine), "\wSzint: \yLv.%d \w(%d/%d XP)", iLv, iXp, iLv * 250);
	menu_additem(menu, szLine, "back");

	formatex(szLine, charsmax(szLine), "\wJatekido (most): \y%d perc %d mp", iSess / 60, iSess % 60);
	menu_additem(menu, szLine, "back");

	formatex(szLine, charsmax(szLine), "\wOsszes jatekido: \y%d ora %d perc^n", iTotal / 3600, (iTotal % 3600) / 60);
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
	new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r S T A T", "SubMenuBack_Handler");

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
	new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r B E A L L I T A S", "Settings_Handler");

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
	new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r F E G Y V E R", "WeaponMenu_Handler");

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
		bPrimary ? "^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r E L S O D L E G E S" : "^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r M A S O D L A G O S",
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

		if (iSel >= 0 && iSel != iMax)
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
