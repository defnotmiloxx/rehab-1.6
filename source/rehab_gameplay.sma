

native rehab_daily_wait(id);
native rehab_claim_daily(id);
native rehab_get_quest(id, qid);
native rehab_claim_quest(id, qid);
native rehab_has_cosmetic(id, itemId);
native rehab_buy_cosmetic(id, itemId, price);
native rehab_top_count(cat);
native rehab_top_get(cat, idx, szName[], nameLen);


#pragma tabsize 0
#include <amxmodx>
#include <amxmisc>
#include <cstrike>
#include <fun>
#include <engine>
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
native rehab_get_cash(id);
native rehab_add_cash(id, amount);

native rehab_get_inv_count(id);
native rehab_get_item_db_id(id, idx);
native rehab_get_item_skin(id, idx);
native rehab_is_item_stattrak(id, idx);
native rehab_get_item_st_kills(id, idx);
native rehab_grant_item(id, skin_id, is_stattrak);
native rehab_remove_item(id, idx);
native rehab_transfer_item(from_id, to_id, idx);
native rehab_get_equipped_idx(id, slot);
native rehab_set_equipped_idx(id, slot, idx);
native rehab_set_active_st(id, st_kills);
native rehab_mkt_count();
native rehab_mkt_get_id(m);
native rehab_mkt_get_skin(m);
native rehab_mkt_is_stattrak(m);
native rehab_mkt_get_price(m);
native rehab_mkt_is_mine(id, m);
native rehab_mkt_get_seller(m, name[], len);
native rehab_mkt_list_item(id, idx, price);
native rehab_mkt_buy_item(id, m);

native rehab_hud_get_main(id);
native rehab_hud_toggle_main(id);
native rehab_hud_get_dmg(id);
native rehab_hud_toggle_dmg(id);
native rehab_hud_get_assists(id);

#define PLUGIN_NAME    "REHAB Unified Gameplay"
#define PLUGIN_VERSION "8.0.0"
#define PLUGIN_AUTHOR  "miloxx"

#define MAX_SKINS      64
#define TASK_LOADOUT   1000
#define TASK_CASE_ROLL 2000

enum { SLOT_AK47 = 0, SLOT_M4A1, SLOT_AWP, SLOT_SCOUT, SLOT_MP5, SLOT_DEAGLE, SLOT_USP, SLOT_FIVESEVEN, SLOT_KNIFE, SLOT_HEGRENADE, SLOT_FLASHBANG, MAX_SLOTS }
enum { RARITY_COMMON = 0, RARITY_RARE, RARITY_EPIC, RARITY_LEGENDARY }
enum _:SkinData { Skin_Slot, Skin_Rarity, Skin_Name[32], Skin_VModel[64], Skin_PModel[64] }

new g_SkinList[MAX_SKINS][SkinData];
new g_iSkinCount = 0;

new const g_szSlotNames[MAX_SLOTS][] = { "AK-47", "M4A1", "AWP", "Scout", "MP5", "Desert Eagle", "USP", "Five-Seven", "Knife", "HE Grenade", "Flashbang" };
new const g_szSlotFolders[MAX_SLOTS][] = { "ak47", "m4a1", "awp", "scout", "mp5", "deagle", "usp", "fiveseven", "knife", "hegrenade", "flashbang" };
new const g_szRarityTags[][] = { "\w[Common]", "\y[Rare]", "\r[Epic]", "\r[LEGENDARY]" };

enum _:WeaponInfo { Wpn_Name[20], Wpn_Entity[20], Wpn_Clip, Wpn_Ammo }
new const g_PrimaryList[][WeaponInfo] = { { "AK-47", "weapon_ak47", 30, 90 }, { "M4A1", "weapon_m4a1", 30, 90 }, { "AWP", "weapon_awp", 10, 30 }, { "Scout", "weapon_scout", 10, 90 }, { "MP5", "weapon_mp5navy", 30, 120 } };
new const g_SecondaryList[][WeaponInfo] = { { "Desert Eagle", "weapon_deagle", 7, 35 }, { "Five-Seven", "weapon_fiveseven", 20, 100 }, { "USP", "weapon_usp", 12, 100 } };
new const g_BlockedBuyCmds[][] = { "buyammo1", "buyammo2", "autobuy", "rebuy", "cl_autobuy", "cl_rebuy", "ak47", "m4a1", "awp", "scout", "mp5", "mp5navy", "deagle", "fiveseven", "usp", "primammo", "secammo", "vest", "vesthelm", "hegren", "flash", "sgren", "nvgs", "defuser" };

new g_Primary[33], g_Secondary[33], bool:g_bCustomModels[33], bool:g_bOpeningCase[33];
new g_iRollStep[33], g_iWonSkin[33], bool:g_bWonStatTrak[33], g_iSelectedSlot[33], g_pDeathFx;
new g_iPendingListIdx[33], g_iTradeTarget[33], g_iTradeOfferFrom[33], g_iTradeOfferIdx[33];
new Float:g_fRoundStartTime, g_iRoundNum;

public plugin_precache()
{
LoadSkinsIni();
for (new i = 0; i != g_iSkinCount; i++)
{
if (g_SkinList[i][Skin_VModel][0] && file_exists(g_SkinList[i][Skin_VModel]))
precache_model(g_SkinList[i][Skin_VModel]);
if (g_SkinList[i][Skin_PModel][0] && file_exists(g_SkinList[i][Skin_PModel]))
precache_model(g_SkinList[i][Skin_PModel]);
}
}

LoadSkinsIni()
{
new szCfgDir[64], szFile[192];
get_configsdir(szCfgDir, charsmax(szCfgDir));
formatex(szFile, charsmax(szFile), "%s/rehab_skins.ini", szCfgDir);
new f = fopen(szFile, "rt");
if (!f) return;

new szLine[160], szWpn[16], szRar[16], szName[32], szSlug[32];
while (!feof(f) && g_iSkinCount != MAX_SKINS)
{
fgets(f, szLine, charsmax(szLine));
trim(szLine);
if (!szLine[0] || szLine[0] == ';' || (szLine[0] == '/' && szLine[1] == '/')) continue;
if (parse(szLine, szWpn, charsmax(szWpn), szRar, charsmax(szRar), szName, charsmax(szName)) != 3) continue;

new iSlot = -1;
for (new s = 0; s != MAX_SLOTS; s++)
if (equali(szWpn, g_szSlotFolders[s])) { iSlot = s; break; }
if (iSlot == -1) continue;

copy(szSlug, charsmax(szSlug), szName);
strtolower(szSlug);
replace_all(szSlug, charsmax(szSlug), " ", "_");

g_SkinList[g_iSkinCount][Skin_Slot] = iSlot;
if (equali(szRar, "rare")) g_SkinList[g_iSkinCount][Skin_Rarity] = RARITY_RARE;
else if (equali(szRar, "epic")) g_SkinList[g_iSkinCount][Skin_Rarity] = RARITY_EPIC;
else if (equali(szRar, "legendary")) g_SkinList[g_iSkinCount][Skin_Rarity] = RARITY_LEGENDARY;
else g_SkinList[g_iSkinCount][Skin_Rarity] = RARITY_COMMON;

formatex(g_SkinList[g_iSkinCount][Skin_Name], charsmax(g_SkinList[][Skin_Name]), "%s | %s", g_szSlotNames[iSlot], szName);
formatex(g_SkinList[g_iSkinCount][Skin_VModel], charsmax(g_SkinList[][Skin_VModel]), "models/rehab/%s/v_%s.mdl", g_szSlotFolders[iSlot], szSlug);
formatex(g_SkinList[g_iSkinCount][Skin_PModel], charsmax(g_SkinList[][Skin_PModel]), "models/rehab/%s/p_%s.mdl", g_szSlotFolders[iSlot], szSlug);
g_iSkinCount++;
}
fclose(f);
}

new bool:g_bUseTracers[33];
new bool:g_bUseGlow[33];

public plugin_init()
{
register_clcmd("rehab_menu", "Cmd_MainMenu");
register_clcmd("spray", "Cmd_MainMenu");
    register_clcmd("say /top10", "Cmd_OpenTop10")
    register_clcmd("say_team /top10", "Cmd_OpenTop10")
    register_clcmd("rehab_top10", "Cmd_OpenTop10")
    register_clcmd("say /menu", "Cmd_MainMenu");
register_clcmd("rehab_mkt_price", "Cmd_MarketPrice");
register_clcmd("buy", "Cmd_WeaponMenu");
register_clcmd("buyequip", "Cmd_WeaponMenu");
for (new i = 0; i != sizeof(g_BlockedBuyCmds); i++)
register_clcmd(g_BlockedBuyCmds[i], "Cmd_BlockBuy");

g_pDeathFx = register_cvar("gc_kp_enable", "1");
register_event("HLTV", "Event_NewRound", "a", "1=0", "2=0");
register_event("TextMsg", "Event_RoundReset", "a", "2=#Game_Commencing", "2=#Game_will_restart_in");
RegisterHam(Ham_Spawn, "player", "fw_PlayerSpawn_Post", 1);
RegisterHam(Ham_Killed, "player", "fw_PlayerKilled_Post", 1);

RegisterHam(Ham_Item_Deploy, "weapon_ak47", "fw_WeaponDeploy_Post", 1);
RegisterHam(Ham_Item_Deploy, "weapon_m4a1", "fw_WeaponDeploy_Post", 1);
RegisterHam(Ham_Item_Deploy, "weapon_awp", "fw_WeaponDeploy_Post", 1);
RegisterHam(Ham_Item_Deploy, "weapon_scout", "fw_WeaponDeploy_Post", 1);
RegisterHam(Ham_Item_Deploy, "weapon_mp5navy", "fw_WeaponDeploy_Post", 1);
RegisterHam(Ham_Item_Deploy, "weapon_deagle", "fw_WeaponDeploy_Post", 1);
RegisterHam(Ham_Item_Deploy, "weapon_usp", "fw_WeaponDeploy_Post", 1);
RegisterHam(Ham_Item_Deploy, "weapon_fiveseven", "fw_WeaponDeploy_Post", 1);
RegisterHam(Ham_Item_Deploy, "weapon_knife", "fw_WeaponDeploy_Post", 1);
RegisterHam(Ham_Item_Deploy, "weapon_hegrenade", "fw_WeaponDeploy_Post", 1);
RegisterHam(Ham_Item_Deploy, "weapon_flashbang", "fw_WeaponDeploy_Post", 1);

RemoveMapEntities("func_buyzone");
RemoveMapEntities("func_bomb_target");
RemoveMapEntities("info_bomb_target");
}
RemoveMapEntities(const szClass[])
{
new iEnt = -1;
while ((iEnt = find_ent_by_class(iEnt, szClass)) > 0)
remove_entity(iEnt);
}

public Event_RoundReset() { g_iRoundNum = 0; }
public Event_NewRound() { g_iRoundNum++; g_fRoundStartTime = get_gametime(); }

bool:CanChangeWeapons(id)
{
if (!is_user_alive(id)) return true;
if ((get_gametime() - g_fRoundStartTime) > 15.0)
{
client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3A fegyvervaltas csak a kor elso 15 masodperceben erheto el!");
return false;
}
return true;
}

public client_putinserver(id)
{
g_Primary[id] = 0; g_Secondary[id] = 0;
g_bCustomModels[id] = true; g_bOpeningCase[id] = false; g_iSelectedSlot[id] = 0;
rehab_set_active_st(id, -1);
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

public fw_PlayerSpawn_Post(id)
{
if (!is_user_alive(id)) return;
remove_task(TASK_LOADOUT + id);
set_task(0.5, "Task_ApplyLoadout", TASK_LOADOUT + id);
}

public Task_ApplyLoadout(taskid) { GivePlayerLoadout(taskid - TASK_LOADOUT); }

GivePlayerLoadout(id)
{
if (!is_user_alive(id)) return;
strip_user_weapons(id);
give_item(id, "weapon_knife");

new p = g_Primary[id];
GiveWeaponWithAmmo(id, g_PrimaryList[p][Wpn_Entity], g_PrimaryList[p][Wpn_Clip], g_PrimaryList[p][Wpn_Ammo]);

new s = g_Secondary[id];
GiveWeaponWithAmmo(id, g_SecondaryList[s][Wpn_Entity], g_SecondaryList[s][Wpn_Clip], g_SecondaryList[s][Wpn_Ammo]);

cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM);
give_item(id, "weapon_hegrenade");
give_item(id, "weapon_flashbang");
client_print(id, print_center, "- %d / 30. kor -", max(1, g_iRoundNum));
}

GiveWeaponWithAmmo(id, const szWeapon[], iClip, iAmmo)
{
new iEnt = give_item(id, szWeapon);
if (iEnt > 0) cs_set_weapon_ammo(iEnt, iClip);
new iWpnId = get_weaponid(szWeapon);
if (iWpnId > 0) cs_set_user_bpammo(id, iWpnId, iAmmo);
}

public fw_PlayerKilled_Post(victim, attacker, shouldgib)
{
if (!get_pcvar_num(g_pDeathFx) || !is_user_connected(attacker) || !is_user_connected(victim) || attacker == victim || !attacker)
return HAM_IGNORED;
static Float:fOrigin[3];
pev(victim, pev_origin, fOrigin);
engfunc(EngFunc_MessageBegin, MSG_PVS, SVC_TEMPENTITY, fOrigin, 0);
write_byte(TE_IMPLOSION);
engfunc(EngFunc_WriteCoord, fOrigin[0]); engfunc(EngFunc_WriteCoord, fOrigin[1]); engfunc(EngFunc_WriteCoord, fOrigin[2]);
write_byte(200); write_byte(100); write_byte(5);
message_end();
engfunc(EngFunc_MessageBegin, MSG_PVS, SVC_TEMPENTITY, fOrigin, 0);
write_byte(TE_PARTICLEBURST);
engfunc(EngFunc_WriteCoord, fOrigin[0]); engfunc(EngFunc_WriteCoord, fOrigin[1]); engfunc(EngFunc_WriteCoord, fOrigin[2]);
write_short(50); write_byte(72); write_byte(6);
message_end();
return HAM_IGNORED;
}

public fw_WeaponDeploy_Post(iEnt)
{
if (!pev_valid(iEnt)) return HAM_IGNORED;
new id = get_pdata_cbase(iEnt, 41, 4);
if (!is_user_alive(id)) return HAM_IGNORED;

new iSlot = GetWeaponSlot(cs_get_weapon_id(iEnt));
if (iSlot == -1) { rehab_set_active_st(id, -1); return HAM_IGNORED; }

new idx = rehab_get_equipped_idx(id, iSlot);
if (idx == -1 || idx >= rehab_get_inv_count(id)) { rehab_set_active_st(id, -1); return HAM_IGNORED; }

if (rehab_is_item_stattrak(id, idx))
rehab_set_active_st(id, rehab_get_item_st_kills(id, idx));
else
rehab_set_active_st(id, -1);

if (!g_bCustomModels[id]) return HAM_IGNORED;

new iSkinId = rehab_get_item_skin(id, idx);
if (iSkinId == -1 || iSkinId >= g_iSkinCount) return HAM_IGNORED;

if (g_SkinList[iSkinId][Skin_VModel][0] && file_exists(g_SkinList[iSkinId][Skin_VModel]))
set_pev(id, pev_viewmodel2, g_SkinList[iSkinId][Skin_VModel]);
if (g_SkinList[iSkinId][Skin_PModel][0] && file_exists(g_SkinList[iSkinId][Skin_PModel]))
set_pev(id, pev_weaponmodel2, g_SkinList[iSkinId][Skin_PModel]);

return HAM_IGNORED;
}

GetWeaponSlot(iWpnId)
{
switch (iWpnId)
{
case CSW_AK47: return SLOT_AK47;
case CSW_M4A1: return SLOT_M4A1;
case CSW_AWP: return SLOT_AWP;
case CSW_SCOUT: return SLOT_SCOUT;
case CSW_MP5NAVY: return SLOT_MP5;
case CSW_DEAGLE: return SLOT_DEAGLE;
case CSW_USP: return SLOT_USP;
case CSW_FIVESEVEN: return SLOT_FIVESEVEN;
case CSW_KNIFE: return SLOT_KNIFE;
case CSW_HEGRENADE: return SLOT_HEGRENADE;
case CSW_FLASHBANG: return SLOT_FLASHBANG;
}
return -1;
}

StartCaseOpen(id)
{
if (g_iSkinCount == 0) { client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Nincs beallitva skin a rehab_skins.ini fajlban!"); return PLUGIN_HANDLED; }
if (g_bOpeningCase[id]) { client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Mar nyitsz egy ladat!"); return PLUGIN_HANDLED; }
if (rehab_get_cases(id) == 0) { client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Nincs egyetlen ladad sem!"); return PLUGIN_HANDLED; }

rehab_add_cases(id, -1);
g_bOpeningCase[id] = true;
g_iRollStep[id] = 0;

new iRoll = random(100), iTarget = RARITY_COMMON;
if (iRoll >= 95) iTarget = RARITY_LEGENDARY;
else if (iRoll >= 80) iTarget = RARITY_EPIC;
else if (iRoll >= 50) iTarget = RARITY_RARE;

new iPool[MAX_SKINS], iCount = 0;
for (new i = 0; i != g_iSkinCount; i++)
if (g_SkinList[i][Skin_Rarity] == iTarget) iPool[iCount++] = i;

g_iWonSkin[id] = (iCount == 0) ? random(g_iSkinCount) : iPool[random(iCount)];
g_bWonStatTrak[id] = bool:(random(100) >= 90);
set_task(0.15, "Task_RollCase", TASK_CASE_ROLL + id, _, _, "a", 16);
return PLUGIN_HANDLED;
}

public Task_RollCase(taskid)
{
new id = taskid - TASK_CASE_ROLL;
if (!is_user_connected(id)) { g_bOpeningCase[id] = false; return PLUGIN_HANDLED; }

g_iRollStep[id]++;
if (16 > g_iRollStep[id])
{
client_print(id, print_center, "[ LADANYITAS... ]^n>> %s <<", g_SkinList[random(g_iSkinCount)][Skin_Name]);
client_cmd(id, "spk buttons/blip1");
return PLUGIN_HANDLED;
}

g_bOpeningCase[id] = false;
new iWon = g_iWonSkin[id], bool:bSt = g_bWonStatTrak[id], szName[32];
rehab_grant_item(id, iWon, bSt ? 1 : 0);
server_core_get_player_name(id, szName, charsmax(szName));

client_cmd(id, "spk fvox/bell");
if (bSt)
{
client_print(id, print_center, "[ STATTRAK NYEREMENY! ]^nStatTrak %s", g_SkinList[iWon][Skin_Name]);
client_print_color(0, id, "^1[^4REHAB^1] ^3%s ^1kinyitott egy ^4StatTrak %s ^1skint!", szName, g_SkinList[iWon][Skin_Name]);
}
else
{
client_print(id, print_center, "[ NYEREMENY! ]^n%s", g_SkinList[iWon][Skin_Name]);
client_print_color(0, id, "^1[^4REHAB^1] ^3%s ^1kinyitott egy ladabol: ^4%s^1!", szName, g_SkinList[iWon][Skin_Name]);
}
return PLUGIN_HANDLED;
}

public Cmd_MainMenu(id) { if (is_user_connected(id)) ShowMainMenu(id); return PLUGIN_HANDLED; }
public Cmd_WeaponMenu(id) { if (is_user_connected(id) && CanChangeWeapons(id)) ShowWeaponMenu(id); return PLUGIN_HANDLED; }
ShowMainMenu(id)
{
new menu = menu_create(fmt("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r M E N U ^n\yEgyenleg: \w$%d", rehab_get_cash(id)), "MainMenu_Handler");
menu_additem(menu, "\y[Fegyvervalaszto]", "weapons");
menu_additem(menu, fmt("\y[Ladanyitas] \w(%d db)", rehab_get_cases(id)), "case");
menu_additem(menu, "\y[Lada Vasarlas] \w($2500)", "buycase");
menu_additem(menu, fmt("\y[Raktar / Skinek] \w(%d db)", rehab_get_inv_count(id)), "inventory");
menu_additem(menu, fmt("\y[Piac / Adas-vetel] \w(%d db)", rehab_mkt_count()), "market");
menu_additem(menu, "\y[Csere Jatekossal]", "trade");
menu_additem(menu, "\y[Jatekosinfo]", "profile");
menu_additem(menu, "\y[Statisztikak]", "stats");
menu_additem(menu, "\y[Napi / Kuldetesek]", "daily_quest");
menu_additem(menu, "\y[Beallitasok]^n", "settings");
menu_additem(menu, "\rKilepes", "exit");
menu_setprop(menu, MPROP_PERPAGE, 0);
menu_display(id, menu);
}

public MainMenu_Handler(id, menu, item)
{
if (item != MENU_EXIT)
{
new szInfo[16]; menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo));
if (equal(szInfo, "weapons")) { if (CanChangeWeapons(id)) ShowWeaponMenu(id); }
else if (equal(szInfo, "case")) StartCaseOpen(id);
else if (equal(szInfo, "buycase"))
{
if (2500 > rehab_get_cash(id))
client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Nincs eleg penzed a lada vasarlashoz! ^1(Szukseges: ^4$2500^1)");
else
{
rehab_add_cash(id, -2500);
rehab_add_cases(id, 1);
client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Vasaroltal ^41 db REHAB Ladat ^1(-$2500)!");
}
ShowMainMenu(id);
}
else if (equal(szInfo, "inventory")) ShowInventorySlotsMenu(id);
else if (equal(szInfo, "market")) ShowMarketCategoryMenu(id);
else if (equal(szInfo, "trade")) ShowTradeTargetMenu(id);
else if (equal(szInfo, "profile")) ShowProfileMenu(id);
else if (equal(szInfo, "stats")) ShowStatsMenu(id);
else if (equal(szInfo, "settings")) ShowSettingsMenu(id);
else if (equal(szInfo, "daily_quest")) Show_DailyQuestMenu(id);
}
menu_destroy(menu);
return PLUGIN_HANDLED;
}

ShowInventorySlotsMenu(id)
{
new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r R A K T A R", "InvSlots_Handler");
new szItem[80], szInfo[4], iTotal = rehab_get_inv_count(id);
for (new i = 0; i != MAX_SLOTS; i++)
{
new idx = rehab_get_equipped_idx(id, i);
if (idx >= 0 && iTotal > idx)
{
new iSkin = rehab_get_item_skin(id, idx);
if (iSkin >= 0 && g_iSkinCount > iSkin)
{
if (rehab_is_item_stattrak(id, idx))
formatex(szItem, charsmax(szItem), "\y[%s] \wStatTrak %s (%d oles)", g_szSlotNames[i], g_SkinList[iSkin][Skin_Name], rehab_get_item_st_kills(id, idx));
else
formatex(szItem, charsmax(szItem), "\y[%s] \w%s", g_szSlotNames[i], g_SkinList[iSkin][Skin_Name]);
}
else formatex(szItem, charsmax(szItem), "\y[%s] \dAlapertelmezett", g_szSlotNames[i]);
}
else formatex(szItem, charsmax(szItem), "\y[%s] \dAlapertelmezett", g_szSlotNames[i]);
num_to_str(i, szInfo, charsmax(szInfo));
menu_additem(menu, szItem, szInfo);
}
menu_setprop(menu, MPROP_PERPAGE, 7);
menu_setprop(menu, MPROP_BACKNAME, "\yElozo oldal");
menu_setprop(menu, MPROP_NEXTNAME, "\yKovetkezo oldal");
menu_setprop(menu, MPROP_EXITNAME, "\rVissza");
menu_display(id, menu);
}

public InvSlots_Handler(id, menu, item)
{
if (item == MENU_EXIT) { menu_destroy(menu); ShowMainMenu(id); return PLUGIN_HANDLED; }
new szInfo[8]; menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo)); menu_destroy(menu);
new iSlot = str_to_num(szInfo);
if (iSlot >= 0 && MAX_SLOTS > iSlot) { g_iSelectedSlot[id] = iSlot; ShowSlotSkinsMenu(id, iSlot); }
return PLUGIN_HANDLED;
}

ShowSlotSkinsMenu(id, iSlot)
{
new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r S K I N E K", "SlotSkins_Handler");
new iEqIdx = rehab_get_equipped_idx(id, iSlot);
menu_additem(menu, iEqIdx == -1 ? "\y[Alapertelmezett] \r[Felszerelve]" : "\y[Alapertelmezett]", "-1");

new szItem[112], szInfo[8], iTotal = rehab_get_inv_count(id);
for (new idx = 0; idx != iTotal; idx++)
{
new iSkin = rehab_get_item_skin(id, idx);
if (iSkin == -1 || iSkin >= g_iSkinCount || g_SkinList[iSkin][Skin_Slot] != iSlot) continue;
new iDbId = rehab_get_item_db_id(id, idx), bool:bSt = bool:rehab_is_item_stattrak(id, idx), iStKills = rehab_get_item_st_kills(id, idx);

if (bSt)
formatex(szItem, charsmax(szItem), iEqIdx == idx ? "%s \y[#%d StatTrak %s] \w(%d oles) \r[Felszerelve]" : "%s \y[#%d StatTrak %s] \w(%d oles)", g_szRarityTags[g_SkinList[iSkin][Skin_Rarity]], iDbId, g_SkinList[iSkin][Skin_Name], iStKills);
else
formatex(szItem, charsmax(szItem), iEqIdx == idx ? "%s \y[#%d %s] \r[Felszerelve]" : "%s \y[#%d %s]", g_szRarityTags[g_SkinList[iSkin][Skin_Rarity]], iDbId, g_SkinList[iSkin][Skin_Name]);

num_to_str(idx, szInfo, charsmax(szInfo));
menu_additem(menu, szItem, szInfo);
}
menu_setprop(menu, MPROP_PERPAGE, 7);
menu_setprop(menu, MPROP_BACKNAME, "\yElozo oldal");
menu_setprop(menu, MPROP_NEXTNAME, "\yKovetkezo oldal");
menu_setprop(menu, MPROP_EXITNAME, "\rVissza");
menu_display(id, menu);
}

public SlotSkins_Handler(id, menu, item)
{
if (item == MENU_EXIT) { menu_destroy(menu); ShowInventorySlotsMenu(id); return PLUGIN_HANDLED; }
new szInfo[8]; menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo)); menu_destroy(menu);
new iSlot = g_iSelectedSlot[id], idx = str_to_num(szInfo);

if (idx == -1) { rehab_set_equipped_idx(id, iSlot, -1); client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Alapertelmezett skin beallitva."); ShowSlotSkinsMenu(id, iSlot); }
else if (idx >= 0 && rehab_get_inv_count(id) > idx) ShowItemActionMenu(id, idx);
return PLUGIN_HANDLED;
}

GetQuickSellPrice(iRarity, bool:bSt)
{
new iBase = 400;
if (iRarity == RARITY_RARE) iBase = 1200;
else if (iRarity == RARITY_EPIC) iBase = 3500;
else if (iRarity == RARITY_LEGENDARY) iBase = 10000;
return bSt ? (iBase * 3) / 2 : iBase;
}

ShowItemActionMenu(id, idx)
{
new iSkin = rehab_get_item_skin(id, idx);
if (iSkin == -1 || iSkin >= g_iSkinCount) { ShowInventorySlotsMenu(id); return; }
g_iPendingListIdx[id] = idx;
new bool:bSt = bool:rehab_is_item_stattrak(id, idx), iQuick = GetQuickSellPrice(g_SkinList[iSkin][Skin_Rarity], bSt);

new menu = menu_create(fmt("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r T A R G Y ^n\y#%d %s%s", rehab_get_item_db_id(id, idx), bSt ? "StatTrak " : "", g_SkinList[iSkin][Skin_Name]), "ItemAction_Handler");
menu_additem(menu, "\y[Felszereles]", "equip");
menu_additem(menu, "\y[Eladas a Piacon] \w(Sajat ar)", "list");
menu_additem(menu, fmt("\y[Gyorseladas] \w(+$%d)^n", iQuick), "quick");
menu_additem(menu, "\rVissza", "back");
menu_setprop(menu, MPROP_PERPAGE, 0);
menu_display(id, menu);
}

public ItemAction_Handler(id, menu, item)
{
if (item != MENU_EXIT)
{
new szInfo[16]; menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo));
new idx = g_iPendingListIdx[id];
if (idx >= 0 && rehab_get_inv_count(id) > idx)
{
new iSkin = rehab_get_item_skin(id, idx), iSlot = g_SkinList[iSkin][Skin_Slot], bool:bSt = bool:rehab_is_item_stattrak(id, idx);
if (equal(szInfo, "equip"))
{
rehab_set_equipped_idx(id, iSlot, idx);
client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Felszerelve: ^4#%d %s%s", rehab_get_item_db_id(id, idx), bSt ? "StatTrak " : "", g_SkinList[iSkin][Skin_Name]);
ShowSlotSkinsMenu(id, iSlot);
}
else if (equal(szInfo, "list"))
{
client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Ird be a kivant eladasi arat ($100 - $999999)!");
client_cmd(id, "messagemode rehab_mkt_price");
}
else if (equal(szInfo, "quick"))
{
new iQuick = GetQuickSellPrice(g_SkinList[iSkin][Skin_Rarity], bSt);
if (rehab_remove_item(id, idx))
{
rehab_add_cash(id, iQuick);
client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Gyorseladas sikeres: ^4+$%d", iQuick);
}
ShowSlotSkinsMenu(id, iSlot);
}
else ShowSlotSkinsMenu(id, iSlot);
}
else ShowInventorySlotsMenu(id);
}
menu_destroy(menu);
return PLUGIN_HANDLED;
}
public Cmd_MarketPrice(id)
{
if (!is_user_connected(id)) return PLUGIN_HANDLED;
new szArg[16]; read_argv(1, szArg, charsmax(szArg)); remove_quotes(szArg); trim(szArg);
new iPrice = str_to_num(szArg), idx = g_iPendingListIdx[id];
if (100 > iPrice || iPrice > 999999)
{
client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Ervenytelen ar! ^1(Minimum: ^4$100^1, Maximum: ^4$999999^1)");
return PLUGIN_HANDLED;
}
if (idx >= 0 && rehab_get_inv_count(id) > idx)
{
new iSkin = rehab_get_item_skin(id, idx), bool:bSt = bool:rehab_is_item_stattrak(id, idx);
if (rehab_mkt_list_item(id, idx, iPrice))
client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Meghirdetve a piacon: ^4%s%s ^1- ^4$%d ^1(StatTrak nullazva)", bSt ? "StatTrak " : "", g_SkinList[iSkin][Skin_Name], iPrice);
}
return PLUGIN_HANDLED;
}

ShowMarketCategoryMenu(id)
{
new menu = menu_create(fmt("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r P I A C ^n\yEgyenleg: \w$%d", rehab_get_cash(id)), "MktCat_Handler");
new szItem[64], szInfo[4], iTotal = rehab_mkt_count();
for (new s = 0; s != MAX_SLOTS; s++)
{
new iCnt = 0;
for (new m = 0; m != iTotal; m++)
{
new iSkin = rehab_mkt_get_skin(m);
if (iSkin >= 0 && g_iSkinCount > iSkin && g_SkinList[iSkin][Skin_Slot] == s) iCnt++;
}
formatex(szItem, charsmax(szItem), "\y[%s] \w(%d elado)", g_szSlotNames[s], iCnt);
num_to_str(s, szInfo, charsmax(szInfo));
menu_additem(menu, szItem, szInfo);
}
menu_setprop(menu, MPROP_PERPAGE, 7);
menu_setprop(menu, MPROP_BACKNAME, "\yElozo oldal");
menu_setprop(menu, MPROP_NEXTNAME, "\yKovetkezo oldal");
menu_setprop(menu, MPROP_EXITNAME, "\rVissza");
menu_display(id, menu);
}

public MktCat_Handler(id, menu, item)
{
if (item == MENU_EXIT) { menu_destroy(menu); ShowMainMenu(id); return PLUGIN_HANDLED; }
new szInfo[8]; menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo)); menu_destroy(menu);
new iSlot = str_to_num(szInfo);
if (iSlot >= 0 && MAX_SLOTS > iSlot) { g_iSelectedSlot[id] = iSlot; ShowMarketListingsMenu(id, iSlot); }
return PLUGIN_HANDLED;
}

ShowMarketListingsMenu(id, iSlot)
{
new menu = menu_create(fmt("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r P I A C ^n\yEgyenleg: \w$%d", rehab_get_cash(id)), "MktList_Handler");
new szItem[112], szInfo[8], szSeller[32], iTotal = rehab_mkt_count(), iAdded = 0;
for (new m = 0; m != iTotal; m++)
{
new iSkin = rehab_mkt_get_skin(m);
if (iSkin == -1 || iSkin >= g_iSkinCount || g_SkinList[iSkin][Skin_Slot] != iSlot) continue;
new bool:bSt = bool:rehab_mkt_is_stattrak(m), iPrice = rehab_mkt_get_price(m), bool:bMine = bool:rehab_mkt_is_mine(id, m);
rehab_mkt_get_seller(m, szSeller, charsmax(szSeller));
if (bMine)
formatex(szItem, charsmax(szItem), "%s \y[%s%s] \w$%d \r[Visszavonas]", g_szRarityTags[g_SkinList[iSkin][Skin_Rarity]], bSt ? "StatTrak " : "", g_SkinList[iSkin][Skin_Name], iPrice);
else
formatex(szItem, charsmax(szItem), "%s \y[%s%s] \w$%d \d(%s)", g_szRarityTags[g_SkinList[iSkin][Skin_Rarity]], bSt ? "StatTrak " : "", g_SkinList[iSkin][Skin_Name], iPrice, szSeller);
num_to_str(m, szInfo, charsmax(szInfo));
menu_additem(menu, szItem, szInfo);
iAdded++;
}
if (iAdded == 0) menu_additem(menu, "\dNincs elado skin ebben a kategoriaban.", "-1");
menu_setprop(menu, MPROP_PERPAGE, 7);
menu_setprop(menu, MPROP_BACKNAME, "\yElozo oldal");
menu_setprop(menu, MPROP_NEXTNAME, "\yKovetkezo oldal");
menu_setprop(menu, MPROP_EXITNAME, "\rVissza");
menu_display(id, menu);
}

public MktList_Handler(id, menu, item)
{
if (item == MENU_EXIT) { menu_destroy(menu); ShowMarketCategoryMenu(id); return PLUGIN_HANDLED; }
new szInfo[8]; menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo)); menu_destroy(menu);
new m = str_to_num(szInfo), iSlot = g_iSelectedSlot[id];
if (m >= 0 && rehab_mkt_count() > m)
{
new iSkin = rehab_mkt_get_skin(m), bool:bSt = bool:rehab_mkt_is_stattrak(m), iPrice = rehab_mkt_get_price(m);
new iRes = rehab_mkt_buy_item(id, m);
if (iRes == 1)
client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Megvasaroltad: ^4%s%s ^1(-$%d)!", bSt ? "StatTrak " : "", g_SkinList[iSkin][Skin_Name], iPrice);
else if (iRes == 2)
client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Visszavontad a hirdetest: ^4%s%s", bSt ? "StatTrak " : "", g_SkinList[iSkin][Skin_Name]);
else if (iRes == -1)
client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Nincs eleg penzed! ^1(Szukseges: ^4$%d^1)", iPrice);
}
ShowMarketListingsMenu(id, iSlot);
return PLUGIN_HANDLED;
}

ShowTradeTargetMenu(id)
{
new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r C S E R E", "TradeTarget_Handler");
new iPlayers[32], iNum, szName[32], szInfo[4], iAdded = 0;
get_players(iPlayers, iNum, "ch");
for (new i = 0; i != iNum; i++)
{
new t = iPlayers[i];
if (t == id) continue;
server_core_get_player_name(t, szName, charsmax(szName));
num_to_str(t, szInfo, charsmax(szInfo));
menu_additem(menu, fmt("\y[%s]", szName), szInfo);
iAdded++;
}
if (iAdded == 0) menu_additem(menu, "\dNincs mas elerheto jatekos.", "-1");
menu_setprop(menu, MPROP_PERPAGE, 7);
menu_setprop(menu, MPROP_BACKNAME, "\yElozo oldal");
menu_setprop(menu, MPROP_NEXTNAME, "\yKovetkezo oldal");
menu_setprop(menu, MPROP_EXITNAME, "\rVissza");
menu_display(id, menu);
}

public TradeTarget_Handler(id, menu, item)
{
if (item == MENU_EXIT) { menu_destroy(menu); ShowMainMenu(id); return PLUGIN_HANDLED; }
new szInfo[8]; menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo)); menu_destroy(menu);
new target = str_to_num(szInfo);
if (target > 0 && is_user_connected(target)) { g_iTradeTarget[id] = target; ShowTradeItemMenu(id); }
else ShowMainMenu(id);
return PLUGIN_HANDLED;
}

ShowTradeItemMenu(id)
{
new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r C S E R E", "TradeItem_Handler");
new szItem[96], szInfo[8], iTotal = rehab_get_inv_count(id);
for (new idx = 0; idx != iTotal; idx++)
{
new iSkin = rehab_get_item_skin(id, idx);
if (iSkin == -1 || iSkin >= g_iSkinCount) continue;
new bool:bSt = bool:rehab_is_item_stattrak(id, idx);
formatex(szItem, charsmax(szItem), "%s \y[#%d %s%s]", g_szRarityTags[g_SkinList[iSkin][Skin_Rarity]], rehab_get_item_db_id(id, idx), bSt ? "StatTrak " : "", g_SkinList[iSkin][Skin_Name]);
num_to_str(idx, szInfo, charsmax(szInfo));
menu_additem(menu, szItem, szInfo);
}
if (iTotal == 0) menu_additem(menu, "\dUres a raktarad.", "-1");
menu_setprop(menu, MPROP_PERPAGE, 7);
menu_setprop(menu, MPROP_BACKNAME, "\yElozo oldal");
menu_setprop(menu, MPROP_NEXTNAME, "\yKovetkezo oldal");
menu_setprop(menu, MPROP_EXITNAME, "\rVissza");
menu_display(id, menu);
}

public TradeItem_Handler(id, menu, item)
{
if (item == MENU_EXIT) { menu_destroy(menu); ShowTradeTargetMenu(id); return PLUGIN_HANDLED; }
new szInfo[8]; menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo)); menu_destroy(menu);
new idx = str_to_num(szInfo), target = g_iTradeTarget[id];
if (idx >= 0 && rehab_get_inv_count(id) > idx && target > 0 && is_user_connected(target))
{
new iSkin = rehab_get_item_skin(id, idx), bool:bSt = bool:rehab_is_item_stattrak(id, idx);
new szFrom[32], szTo[32];
server_core_get_player_name(id, szFrom, charsmax(szFrom));
server_core_get_player_name(target, szTo, charsmax(szTo));

g_iTradeOfferFrom[target] = id;
g_iTradeOfferIdx[target] = idx;

client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Csere ajanlat elkuldve: ^4%s ^1(%s%s)", szTo, bSt ? "StatTrak " : "", g_SkinList[iSkin][Skin_Name]);
client_print_color(target, print_team_default, "^1[^4REHAB^1] ^3%s ^1csere ajanlatot kuldott: ^4%s%s", szFrom, bSt ? "StatTrak " : "", g_SkinList[iSkin][Skin_Name]);

new offerMenu = menu_create(fmt("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r A J A N L A T ^n\y%s: \w%s%s", szFrom, bSt ? "StatTrak " : "", g_SkinList[iSkin][Skin_Name]), "TradeOffer_Handler");
menu_additem(offerMenu, "\y[Elfogadas] \w(StatTrak nullazodik)", "accept");
menu_additem(offerMenu, "\r[Elutasitas]", "decline");
menu_setprop(offerMenu, MPROP_PERPAGE, 0);
menu_display(target, offerMenu);
}
return PLUGIN_HANDLED;
}

public TradeOffer_Handler(id, menu, item)
{
new fromId = g_iTradeOfferFrom[id], idx = g_iTradeOfferIdx[id];
if (item != MENU_EXIT)
{
new szInfo[16]; menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo));
if (equal(szInfo, "accept") && fromId > 0 && is_user_connected(fromId) && idx >= 0 && rehab_get_inv_count(fromId) > idx)
{
new iSkin = rehab_get_item_skin(fromId, idx), bool:bSt = bool:rehab_is_item_stattrak(fromId, idx);
if (rehab_transfer_item(fromId, id, idx))
{
client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Csere sikeres! Megkaptad: ^4%s%s ^1(StatTrak nullazva)", bSt ? "StatTrak " : "", g_SkinList[iSkin][Skin_Name]);
client_print_color(fromId, print_team_default, "^1[^4REHAB^1] ^3Csere elfogadva: ^4%s%s", bSt ? "StatTrak " : "", g_SkinList[iSkin][Skin_Name]);
}
}
else if (fromId > 0 && is_user_connected(fromId))
client_print_color(fromId, print_team_default, "^1[^4REHAB^1] ^3A csere ajanlatot elutasitottak.");
}
menu_destroy(menu);
return PLUGIN_HANDLED;
}
ShowProfileMenu(id)
{
new szName[32], szLine[96]; server_core_get_player_name(id, szName, charsmax(szName));
new iSess = server_core_get_player_session_time(id), iTotal = server_core_get_player_playtime(id, 0), iLv = rehab_get_level(id), iXp = rehab_get_xp(id);
new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r I N F O", "SubMenuBack_Handler");
formatex(szLine, charsmax(szLine), "\y[Nev] \w%s", szName[0] ? szName : "Ismeretlen"); menu_additem(menu, szLine, "back");
formatex(szLine, charsmax(szLine), "\y[Szint] \wLv.%d (%d/%d XP)", iLv, iXp, iLv * 250); menu_additem(menu, szLine, "back");
formatex(szLine, charsmax(szLine), "\y[Jatekido] \w%d perc %d mp", iSess / 60, iSess % 60); menu_additem(menu, szLine, "back");
formatex(szLine, charsmax(szLine), "\y[Osszes ido] \w%d ora %d perc^n", iTotal / 3600, (iTotal % 3600) / 60); menu_additem(menu, szLine, "back");
menu_additem(menu, "\rVissza", "back"); menu_setprop(menu, MPROP_PERPAGE, 0); menu_display(id, menu);
}

ShowStatsMenu(id)
{
new iKills = server_core_get_player_kills(id), iDeaths = server_core_get_player_deaths(id), iAssists = rehab_hud_get_assists(id);
new Float:fKD = iDeaths > 0 ? float(iKills) / float(iDeaths) : float(iKills);
new szLine[96], menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r S T A T", "SubMenuBack_Handler");
formatex(szLine, charsmax(szLine), "\y[Olesek] \w%d", iKills); menu_additem(menu, szLine, "back");
formatex(szLine, charsmax(szLine), "\y[Halalok] \w%d", iDeaths); menu_additem(menu, szLine, "back");
formatex(szLine, charsmax(szLine), "\y[Asszisztok] \w%d", iAssists); menu_additem(menu, szLine, "back");
formatex(szLine, charsmax(szLine), "\y[K/D Arany] \w%.2f^n", fKD); menu_additem(menu, szLine, "back");
menu_additem(menu, "\rVissza", "back"); menu_setprop(menu, MPROP_PERPAGE, 0); menu_display(id, menu);
}

public SubMenuBack_Handler(id, menu, item) { menu_destroy(menu); if (item != MENU_EXIT) ShowMainMenu(id); return PLUGIN_HANDLED; }

ShowSettingsMenu(id)
{
new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r B E A L L I T A S", "Settings_Handler");
menu_additem(menu, fmt("\y[Egyedi HUD] %s", rehab_hud_get_main(id) ? "\w[BE]" : "\r[KI]"), "hud");
menu_additem(menu, fmt("\y[Sebzes kijelzo] %s", rehab_hud_get_dmg(id) ? "\w[BE]" : "\r[KI]"), "dmg");
menu_additem(menu, fmt("\y[Egyedi skinek] %s^n", g_bCustomModels[id] ? "\w[BE]" : "\r[KI]"), "models");
menu_additem(menu, "\rVissza", "back"); menu_setprop(menu, MPROP_PERPAGE, 0); menu_display(id, menu);
}

public Settings_Handler(id, menu, item)
{
if (item != MENU_EXIT)
{
new szInfo[16]; menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo));
if (equal(szInfo, "hud")) rehab_hud_toggle_main(id);
else if (equal(szInfo, "dmg")) rehab_hud_toggle_dmg(id);
else if (equal(szInfo, "models")) g_bCustomModels[id] = !g_bCustomModels[id];
else if (equal(szInfo, "back")) { menu_destroy(menu); ShowMainMenu(id); return PLUGIN_HANDLED; }
menu_destroy(menu); ShowSettingsMenu(id); return PLUGIN_HANDLED;
}
menu_destroy(menu);
return PLUGIN_HANDLED;
}

ShowWeaponMenu(id)
{
new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r F E G Y V E R", "WeaponMenu_Handler");
menu_additem(menu, "\y[Elsodleges Fegyver]", "primary");
menu_additem(menu, "\y[Masodlagos Fegyver]", "secondary");
menu_additem(menu, "\y[Felszereles Mentes]^n", "apply");
menu_additem(menu, "\rVissza", "back");
menu_setprop(menu, MPROP_PERPAGE, 0); menu_display(id, menu);
}

public WeaponMenu_Handler(id, menu, item)
{
if (item != MENU_EXIT)
{
new szInfo[16]; menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo));
if (equal(szInfo, "primary")) ShowWeaponSelectMenu(id, true);
else if (equal(szInfo, "secondary")) ShowWeaponSelectMenu(id, false);
else if (equal(szInfo, "apply")) { if (is_user_alive(id) && CanChangeWeapons(id)) { GivePlayerLoadout(id); client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Felszereles frissitve!"); } }
else if (equal(szInfo, "back")) ShowMainMenu(id);
}
menu_destroy(menu);
return PLUGIN_HANDLED;
}

ShowWeaponSelectMenu(id, bool:bPrimary)
{
new menu = menu_create(bPrimary ? "^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r E L S O D L E G E S" : "^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \r M A S O D L A G O S", bPrimary ? "Primary_Handler" : "Secondary_Handler");
new iMax = bPrimary ? sizeof(g_PrimaryList) : sizeof(g_SecondaryList), iSelected = bPrimary ? g_Primary[id] : g_Secondary[id];
new szItem[64], szInfo[4], szWpnName[24];
for (new i = 0; i != iMax; i++)
{
if (bPrimary) copy(szWpnName, charsmax(szWpnName), g_PrimaryList[i][Wpn_Name]);
else copy(szWpnName, charsmax(szWpnName), g_SecondaryList[i][Wpn_Name]);
formatex(szItem, charsmax(szItem), iSelected == i ? "\y[%s] \r[Kivalasztva]" : "\y[%s]", szWpnName);
num_to_str(i, szInfo, charsmax(szInfo)); menu_additem(menu, szItem, szInfo);
}
menu_additem(menu, "^n\rVissza", "back"); menu_setprop(menu, MPROP_PERPAGE, 0); menu_display(id, menu);
}

public Primary_Handler(id, menu, item) { HandleWeaponSelect(id, menu, item, true); return PLUGIN_HANDLED; }
public Secondary_Handler(id, menu, item) { HandleWeaponSelect(id, menu, item, false); return PLUGIN_HANDLED; }

HandleWeaponSelect(id, menu, item, bool:bPrimary)
{
if (item != MENU_EXIT)
{
new szInfo[8]; menu_item_getinfo(menu, item, _, szInfo, charsmax(szInfo));
if (equal(szInfo, "back")) { menu_destroy(menu); ShowWeaponMenu(id); return PLUGIN_HANDLED; }
new iSel = str_to_num(szInfo), iMax = bPrimary ? sizeof(g_PrimaryList) : sizeof(g_SecondaryList);
if (iSel >= 0 && iSel != iMax)
{
if (bPrimary) { g_Primary[id] = iSel; client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Elsodleges: ^4%s", g_PrimaryList[iSel][Wpn_Name]); }
else { g_Secondary[id] = iSel; client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Masodlagos: ^4%s", g_SecondaryList[iSel][Wpn_Name]); }
if (is_user_alive(id) && CanChangeWeapons(id)) GivePlayerLoadout(id);
}
menu_destroy(menu); ShowWeaponSelectMenu(id, bPrimary); return PLUGIN_HANDLED;
}
menu_destroy(menu);
return PLUGIN_HANDLED;
}

public Cmd_BlockBuy(id) { return PLUGIN_HANDLED; }
public Cmd_OpenTop10(id) { Show_TopMenu(id, 0); return PLUGIN_HANDLED; }
public Show_TopMenu(id, iCat) {
    new szTitle[256], szCat[32]
    copy(szCat, charsmax(szCat), (iCat == 0) ? "Olesek" : ((iCat == 1) ? "Szint" : "Vagyon"))
    formatex(szTitle, charsmax(szTitle), "^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \rT O P L I S T A \y(%s)", szCat)
    new hMenu = menu_create(szTitle, "Handle_TopMenu")
    new iCnt = rehab_top_count(iCat), szName[32], szItem[96], iVal
    for (new i = 0; i < iCnt; i++) {
        iVal = rehab_top_get(iCat, i, szName, charsmax(szName))
        formatex(szItem, charsmax(szItem), "\y[%d.] \w%s \y- %d", i + 1, szName, iVal)
        menu_additem(hMenu, szItem, "0")
    }
    menu_setprop(hMenu, MPROP_BACKNAME, "\yElozo oldal"); menu_setprop(hMenu, MPROP_NEXTNAME, "\yKovetkezo oldal")
    menu_setprop(hMenu, MPROP_EXITNAME, "\rVissza"); menu_display(id, hMenu)
}
public Handle_TopMenu(id, hMenu, iItem) { menu_destroy(hMenu); return PLUGIN_HANDLED; }
public Show_DailyQuestMenu(id) {
    new szTitle[256], iWait = rehab_daily_wait(id), szLine[128]
    formatex(szTitle, charsmax(szTitle), "^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \rN A P I  &  K U L D E T E S E K^n\yEgyenleg: \w$%d", rehab_get_cash(id))
    new hMenu = menu_create(szTitle, "Handle_DailyQuestMenu")
    if (iWait > 0) formatex(szLine, charsmax(szLine), "\y[Napi Jutalom] \rVarakozas: %d mp", iWait)
    else formatex(szLine, charsmax(szLine), "\y[Napi Jutalom] \w+1 Lada & +$1500")
    menu_additem(hMenu, szLine, "daily")
    formatex(szLine, charsmax(szLine), "\y[10 Fejlovés] \w%d/10 ($1500, +100 XP)", rehab_get_quest(id, 0)); menu_additem(hMenu, szLine, "q0")
    formatex(szLine, charsmax(szLine), "\y[2 Kes Oles] \w%d/2 (1 Lada, +150 XP)", rehab_get_quest(id, 1)); menu_additem(hMenu, szLine, "q1")
    formatex(szLine, charsmax(szLine), "\y[25 Oles] \w%d/25 ($2500, +200 XP)", rehab_get_quest(id, 2)); menu_additem(hMenu, szLine, "q2")
    menu_setprop(hMenu, MPROP_EXITNAME, "\rVissza"); menu_display(id, hMenu)
}
public Handle_DailyQuestMenu(id, hMenu, iItem) {
    if (iItem >= 0) {
        new szCmd[16], iDummy; menu_item_getinfo(hMenu, iItem, iDummy, szCmd, charsmax(szCmd), "", 0, iDummy)
        if (equal(szCmd, "daily") && rehab_claim_daily(id)) client_print_color(id, id, "^1[^4REHAB^1] ^3Napi jutalom ^1atveve: ^4+1 Lada, +$1500")
        else if (equal(szCmd, "q0") && rehab_claim_quest(id, 0)) client_print_color(id, id, "^1[^4REHAB^1] ^3Kuldetes ^1kesz: ^4+$1500, +100 XP")
        else if (equal(szCmd, "q1") && rehab_claim_quest(id, 1)) client_print_color(id, id, "^1[^4REHAB^1] ^3Kuldetes ^1kesz: ^4+1 Lada, +150 XP")
        else if (equal(szCmd, "q2") && rehab_claim_quest(id, 2)) client_print_color(id, id, "^1[^4REHAB^1] ^3Kuldetes ^1kesz: ^4+$2500, +200 XP")
    }
    menu_destroy(hMenu); return PLUGIN_HANDLED;
}
public Show_VipMenu(id) {
    new szTitle[256], szItem[128]
    formatex(szTitle, charsmax(szTitle), "^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \rV I P  &  K O S M E T I K A^n\yEgyenleg: \w$%d", rehab_get_cash(id))
    new hMenu = menu_create(szTitle, "Handle_VipMenu")
    formatex(szItem, charsmax(szItem), "\y[[VIP] Chat] \w%s", rehab_has_cosmetic(id, 1) ? "Megvasarolva" : "$25000"); menu_additem(hMenu, szItem, "1")
    formatex(szItem, charsmax(szItem), "\y[Arany Nyomkoveto] \w%s", rehab_has_cosmetic(id, 2) ? (g_bUseTracers[id] ? "BE" : "KI") : "$40000"); menu_additem(hMenu, szItem, "2")
    formatex(szItem, charsmax(szItem), "\y[VIP Aura/Glow] \w%s", rehab_has_cosmetic(id, 4) ? (g_bUseGlow[id] ? "BE" : "KI") : "$60000"); menu_additem(hMenu, szItem, "4")
    menu_setprop(hMenu, MPROP_EXITNAME, "\rVissza"); menu_display(id, hMenu)
}
public Handle_VipMenu(id, hMenu, iItem) {
    if (iItem >= 0) {
        new szCmd[8], iDummy; menu_item_getinfo(hMenu, iItem, iDummy, szCmd, charsmax(szCmd), "", 0, iDummy)
        new iBit = str_to_num(szCmd), iPrice = (iBit == 1) ? 25000 : ((iBit == 2) ? 40000 : 60000)
        if (!rehab_has_cosmetic(id, iBit)) rehab_buy_cosmetic(id, iBit, iPrice)
        if (iBit == 2 && rehab_has_cosmetic(id, 2)) g_bUseTracers[id] = !g_bUseTracers[id]
        if (iBit == 4 && rehab_has_cosmetic(id, 4)) { g_bUseGlow[id] = !g_bUseGlow[id]; ApplyVipGlow(id); }
    }
    menu_destroy(hMenu); return PLUGIN_HANDLED;
}
public ApplyVipGlow(id) {
    if (!is_user_connected(id) || !is_user_alive(id)) return
    if (rehab_has_cosmetic(id, 4) && g_bUseGlow[id]) {
        new CsTeams:iTeam = cs_get_user_team(id)
        if (iTeam == CS_TEAM_T) set_user_rendering(id, kRenderFxGlowShell, 220, 60, 60, kRenderNormal, 12)
        else if (iTeam == CS_TEAM_CT) set_user_rendering(id, kRenderFxGlowShell, 60, 140, 240, kRenderNormal, 12)
    } else set_user_rendering(id)
}
public fw_TraceAttack_Post(iEnt, iAttacker, Float:fDmg, Float:fDir[3], iTrace, iDmgBits) {
    if (!is_user_connected(iAttacker) || !rehab_has_cosmetic(iAttacker, 2) || !g_bUseTracers[iAttacker]) return
    new Float:fStart[3], Float:fEnd[3]; pev(iAttacker, pev_origin, fStart); get_tr2(iTrace, TR_vecEndPos, fEnd)
    message_begin(MSG_BROADCAST, SVC_TEMPENTITY); write_byte(TE_TRACER)
    engfunc(EngFunc_WriteCoord, fStart[0]); engfunc(EngFunc_WriteCoord, fStart[1]); engfunc(EngFunc_WriteCoord, fStart[2])
    engfunc(EngFunc_WriteCoord, fEnd[0]); engfunc(EngFunc_WriteCoord, fEnd[1]); engfunc(EngFunc_WriteCoord, fEnd[2]); message_end()
}

public ShowDailyQuestMenu(id) {
    if (!is_user_connected(id)) return
    new menu = menu_create("^n^n^n^n^n^n^n^n^n^n^n^n\rR E H A B \w| \rN A P I  &  K U L D E T E S E K", "DailyQuest_Handler")
    new iWait = rehab_daily_wait(id)
    new szDaily[64]
    if (iWait <= 0) {
        menu_additem(menu, "\yNapi jutalom \w[\rELERHETO\w]", "daily")
    } else {
        formatex(szDaily, charsmax(szDaily), "\dNapi jutalom (%d mp)", iWait)
        menu_additem(menu, szDaily, "daily_wait")
    }

    new cur, req = 10, szItem[128], szQId[16]
    new const szNames[3][] = { "Fejlovesegek (HS)", "Keselesek", "Osszes oles" }
    new const iReqs[3] = { 10, 2, 25 }
    for (new q = 0; q < 3; q++) {
        cur = rehab_get_quest(id, q)
        req = iReqs[q]
        if (cur >= req)
            formatex(szItem, charsmax(szItem), "\w%s \y[%d/%d] \r[IGENYELHETO]", szNames[q], cur, req)
        else
            formatex(szItem, charsmax(szItem), "\w%s \d[%d/%d]", szNames[q], cur, req)
        formatex(szQId, charsmax(szQId), "q_%d", q)
        menu_additem(menu, szItem, szQId)
    }
    menu_setprop(menu, MPROP_EXITNAME, "Vissza")
    menu_display(id, menu, 0)
}

public DailyQuest_Handler(id, menu, item) {
    if (item == MENU_EXIT) {
        menu_destroy(menu)
        ShowMainMenu(id)
        return PLUGIN_HANDLED
    }
    new szInfo[16], dummy
    menu_item_getinfo(menu, item, dummy, szInfo, charsmax(szInfo), "", 0, dummy)
    menu_destroy(menu)

    if (equal(szInfo, "daily")) {
        new iReward = rehab_claim_daily(id)
        client_print_color(id, print_team_default, "^1[^4REHAB^1] ^3Napi jutalom igenyelve: ^4+%d", iReward)
    } else if (equal(szInfo, "q_0")) {
        rehab_claim_quest(id, 0)
    } else if (equal(szInfo, "q_1")) {
        rehab_claim_quest(id, 1)
    } else if (equal(szInfo, "q_2")) {
        rehab_claim_quest(id, 2)
    }
    ShowDailyQuestMenu(id)
    return PLUGIN_HANDLED
}
