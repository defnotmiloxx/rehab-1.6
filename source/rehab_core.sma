#pragma tabsize 0
#include <amxmodx>
#include <amxmisc>
#include <cstrike>
#include <fakemeta>
#include <hamsandwich>
#include <sqlx>

#define PLUGIN_NAME    "REHAB Unified Core"
#define PLUGIN_VERSION "6.0.0"
#define PLUGIN_AUTHOR  "REHAB Development"

#define MAX_PLAYERS     32
#define MAX_SPEC_BOTS   3
#define MAX_ADS         8
#define MAX_INV_ITEMS   128
#define MAX_EQUIP_SLOTS 16
#define MAX_MARKET      128
#define MAX_CASH        999999

#define TASK_SPEC_BOTS  81001
#define TASK_SPEC_ADS   81002

#define IDENTITY_NONE   0
#define IDENTITY_STEAM  1
#define IDENTITY_VALVE  2
#define IDENTITY_LAN    3

enum
{
SQL_INIT = 0,
SQL_PROFILE_INSERT,
SQL_PROFILE_SELECT,
SQL_IDENTITY_LINK,
SQL_STATS_LOAD,
SQL_INVENTORY_LOAD,
SQL_ITEM_INSERTED,
SQL_MARKET_LOAD,
SQL_IGNORE
}

new Handle:g_hDbTuple = Empty_Handle;
new bool:g_bDbReady = false;
new g_iDbInitStep = 0;

new g_szName[MAX_PLAYERS + 1][32];
new g_szAuth[MAX_PLAYERS + 1][35];
new bool:g_bConnected[MAX_PLAYERS + 1];
new bool:g_bAuthorized[MAX_PLAYERS + 1];
new bool:g_bAlive[MAX_PLAYERS + 1];
new g_iDbKills[MAX_PLAYERS + 1];
new g_iDbDeaths[MAX_PLAYERS + 1];
new g_iDbSuicides[MAX_PLAYERS + 1];
new g_iDbPlaytime[MAX_PLAYERS + 1];

new g_iXp[MAX_PLAYERS + 1];
new g_iLevel[MAX_PLAYERS + 1];
new g_iCases[MAX_PLAYERS + 1];
new g_iCash[MAX_PLAYERS + 1];
new g_iRoundFrags[MAX_PLAYERS + 1];

new g_iInvCount[MAX_PLAYERS + 1];
new g_iItemDbId[MAX_PLAYERS + 1][MAX_INV_ITEMS];
new g_iItemSkinId[MAX_PLAYERS + 1][MAX_INV_ITEMS];
new bool:g_bItemStatTrak[MAX_PLAYERS + 1][MAX_INV_ITEMS];
new g_iItemStKills[MAX_PLAYERS + 1][MAX_INV_ITEMS];
new g_iEquippedItemIdx[MAX_PLAYERS + 1][MAX_EQUIP_SLOTS];
new g_iActiveStKills[MAX_PLAYERS + 1];

// Live Community Market Cache
new g_iMktCount = 0;
new g_iMktId[MAX_MARKET];
new g_iMktSellerProfile[MAX_MARKET];
new g_szMktSellerName[MAX_MARKET][32];
new g_iMktItemDbId[MAX_MARKET];
new g_iMktSkinId[MAX_MARKET];
new bool:g_bMktStatTrak[MAX_MARKET];
new g_iMktPrice[MAX_MARKET];

new bool:g_bIdReady[MAX_PLAYERS + 1];
new g_iProfileId[MAX_PLAYERS + 1];
new g_iIdType[MAX_PLAYERS + 1];
new g_szIdValue[MAX_PLAYERS + 1][160];
new g_iGen[MAX_PLAYERS + 1];
new g_iSessionStart[MAX_PLAYERS + 1];
new g_iLastSession[MAX_PLAYERS + 1];

new g_iBotUserIds[MAX_SPEC_BOTS];
new g_pBotEnabled, g_pBotCount, g_pBotNames[MAX_SPEC_BOTS];
new g_pAdsEnabled, g_pAdInterval, g_pAds[MAX_ADS];
new g_iLastAd = -1;
new g_iMsgMoney;

public plugin_natives()
{
    register_native("rehab_claim_daily", "native_claim_daily")
    register_native("rehab_daily_wait", "native_daily_wait")
    register_native("rehab_get_quest", "native_get_quest")
    register_native("rehab_claim_quest", "native_claim_quest")
    register_native("rehab_has_cosmetic", "native_has_cosmetic")
    register_native("rehab_buy_cosmetic", "native_buy_cosmetic")
    register_native("rehab_top_count", "native_top_count")
    register_native("rehab_top_get", "native_top_get")
register_native("server_database_is_ready", "Native_DbReady");
register_native("server_identity_is_ready", "Native_IdReady");
register_native("server_identity_get_profile_id", "Native_IdProfile");
register_native("server_identity_get_type", "Native_IdType");
register_native("server_identity_get_value", "Native_IdValue");

register_native("server_core_is_player_connected", "Native_IsConnected");
register_native("server_core_is_player_authorized", "Native_IsAuthorized");
register_native("server_core_is_player_alive", "Native_IsAlive");
register_native("server_core_get_player_name", "Native_GetName");
register_native("server_core_get_player_auth_id", "Native_GetAuth");
register_native("server_core_get_player_team", "Native_GetTeam");
register_native("server_core_get_player_kills", "Native_GetKills");
register_native("server_core_get_player_deaths", "Native_GetDeaths");
register_native("server_core_get_player_suicides", "Native_GetSuicides");
register_native("server_core_get_player_session_time", "Native_GetSessionTime");
register_native("server_core_get_player_last_session_time", "Native_GetLastSessionTime");
register_native("server_core_get_player_playtime", "Native_GetPlaytime");

register_native("server_chat_send_all", "Native_ChatAll");
register_native("server_chat_send_player", "Native_ChatPlayer");
register_native("server_chat_send_team", "Native_ChatTeam");

register_native("rehab_get_xp", "Native_GetXp");
register_native("rehab_get_level", "Native_GetLevel");
register_native("rehab_get_cases", "Native_GetCases");
register_native("rehab_add_cases", "Native_AddCases");
register_native("rehab_get_cash", "Native_GetCash");
register_native("rehab_add_cash", "Native_AddCash");

register_native("rehab_get_inv_count", "Native_GetInvCount");
register_native("rehab_get_item_db_id", "Native_GetItemDbId");
register_native("rehab_get_item_skin", "Native_GetItemSkin");
register_native("rehab_is_item_stattrak", "Native_IsItemStatTrak");
register_native("rehab_get_item_st_kills", "Native_GetItemStKills");
register_native("rehab_grant_item", "Native_GrantItem");
register_native("rehab_remove_item", "Native_RemoveItem");
register_native("rehab_transfer_item", "Native_TransferItem");
register_native("rehab_get_equipped_idx", "Native_GetEquippedIdx");
register_native("rehab_set_equipped_idx", "Native_SetEquippedIdx");
register_native("rehab_set_active_st", "Native_SetActiveSt");
register_native("rehab_get_active_st", "Native_GetActiveSt");

register_native("rehab_mkt_count", "Native_MktCount");
register_native("rehab_mkt_get_id", "Native_MktGetId");
register_native("rehab_mkt_get_skin", "Native_MktGetSkin");
register_native("rehab_mkt_is_stattrak", "Native_MktIsStatTrak");
register_native("rehab_mkt_get_price", "Native_MktGetPrice");
register_native("rehab_mkt_is_mine", "Native_MktIsMine");
register_native("rehab_mkt_get_seller", "Native_MktGetSeller");
register_native("rehab_mkt_list_item", "Native_MktListItem");
register_native("rehab_mkt_buy_item", "Native_MktBuyItem");
}
new g_iLastDaily[33], g_iQuestHs[33], g_iQuestKnife[33], g_iQuestKills[33], g_iCosmetics[33]
new g_iTopCount[3], g_iTopValues[3][10], g_szTopNames[3][10][32]

public plugin_init()
{
register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);

register_clcmd("say", "Cmd_Say");
register_clcmd("say_team", "Cmd_SayTeam");

register_concmd("server_info", "Cmd_ServerInfo", ADMIN_RCON);
register_concmd("rehab_specbot_reload", "Cmd_SpecReload", ADMIN_RCON);
register_concmd("rehab_specbot_status", "Cmd_SpecStatus", ADMIN_RCON);
register_concmd("rehab_specbot_ad", "Cmd_SpecAd", ADMIN_RCON);
register_concmd("rehab_givecase", "Cmd_GiveCase", ADMIN_RCON);
register_concmd("rehab_givecash", "Cmd_GiveCash", ADMIN_RCON);

g_pBotEnabled  = register_cvar("rehab_specbot_enabled", "1");
g_pBotCount    = register_cvar("rehab_specbot_count", "3");
g_pBotNames[0] = register_cvar("rehab_specbot_name1", ".:[REHAB - DD2]:.");
g_pBotNames[1] = register_cvar("rehab_specbot_name2", "discord.gg/APhAMUhbPB");
g_pBotNames[2] = register_cvar("rehab_specbot_name3", "Made by miloxx, with <3!");

g_pAdsEnabled = register_cvar("rehab_specbot_ads", "1");
g_pAdInterval = register_cvar("rehab_specbot_ad_interval", "90");
g_pAds[0]     = register_cvar("rehab_specbot_ad1", "Csatlakozz: discord.gg/APhAMUhbPB");
g_pAds[1]     = register_cvar("rehab_specbot_ad2", "Nyiss ladakat a /menu vagy B/T menuben!");
g_pAds[2]     = register_cvar("rehab_specbot_ad3", "Add el vagy csereld el a skinjeidet a [Piac] menuben!");
g_pAds[3]     = register_cvar("rehab_specbot_ad4", "Made by miloxx, with <3!");
g_pAds[4]     = register_cvar("rehab_specbot_ad5", "Csatlakozz a REHAB Discordhoz: discord.gg/APhAMUhbPB");

g_iMsgMoney = get_user_msgid("Money");
register_message(g_iMsgMoney, "Msg_Money");

register_event("DeathMsg", "Event_CoreDeathMsg", "a");
register_event("HLTV", "Event_CoreNewRound", "a", "1=0", "2=0");
register_event("SendAudio", "Event_TwinWin", "a", "2=%!MRAD_terwin");
register_event("SendAudio", "Event_CtWin", "a", "2=%!MRAD_ctwin");
RegisterHam(Ham_Spawn, "player", "fw_CoreSpawn_Post", 1);

set_task(5.0, "Task_MaintainBots", TASK_SPEC_BOTS, _, _, "b");
set_task(floatmax(10.0, get_pcvar_float(g_pAdInterval)), "Task_Advertisement", TASK_SPEC_ADS, _, _, "b");

if (!SQL_SetAffinity("sqlite")) { set_fail_state("[REHAB CORE] SQLite nem erheto el!"); return; }
g_hDbTuple = SQL_MakeDbTuple("", "", "", "rehab");
if (g_hDbTuple == Empty_Handle) { set_fail_state("[REHAB CORE] SQLite kapcsolat sikertelen!"); return; }

DbInitStep();
}

public plugin_end()
{
g_bDbReady = false;
remove_task(TASK_SPEC_BOTS);
remove_task(TASK_SPEC_ADS);
for (new i = 0; i != MAX_SPEC_BOTS; i++) RemoveSpecBot(i);
if (g_hDbTuple != Empty_Handle) { SQL_FreeHandle(g_hDbTuple); g_hDbTuple = Empty_Handle; }
}

public Msg_Money(msgid, dest, id)
{
if (id > 0 && id <= MAX_PLAYERS && g_bConnected[id])
set_msg_arg_int(1, ARG_LONG, g_iCash[id]);
return PLUGIN_CONTINUE;
}

SyncPlayerCashHud(id)
{
if (!IsPlayerOk(id)) return;
g_iCash[id] = clamp(g_iCash[id], 0, MAX_CASH);
set_pdata_int(id, 115, min(g_iCash[id], 16000));
message_begin(MSG_ONE, g_iMsgMoney, _, id);
write_long(g_iCash[id]);
write_byte(0);
message_end();
}

DbInitStep()
{
new szQuery[768];
switch (g_iDbInitStep)
{
case 0: formatex(szQuery, charsmax(szQuery), "CREATE TABLE IF NOT EXISTS `players` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `primary_identity` VARCHAR(160) NOT NULL UNIQUE, `display_name` VARCHAR(64) NOT NULL DEFAULT '', `created_at` INTEGER NOT NULL, `last_seen` INTEGER NOT NULL DEFAULT 0);");
case 1: formatex(szQuery, charsmax(szQuery), "CREATE TABLE IF NOT EXISTS `player_identities` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `player_id` INTEGER NOT NULL, `identity_type` VARCHAR(16) NOT NULL, `identity_value` VARCHAR(160) NOT NULL UNIQUE, `created_at` INTEGER NOT NULL);");
case 2: formatex(szQuery, charsmax(szQuery), "CREATE TABLE IF NOT EXISTS `player_stats` (`player_id` INTEGER NOT NULL PRIMARY KEY, `kills` INTEGER NOT NULL DEFAULT 0, `deaths` INTEGER NOT NULL DEFAULT 0, `suicides` INTEGER NOT NULL DEFAULT 0);");
case 3: formatex(szQuery, charsmax(szQuery), "CREATE TABLE IF NOT EXISTS `player_sessions` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `player_id` INTEGER NOT NULL, `session_start` INTEGER NOT NULL, `session_end` INTEGER NOT NULL, `duration` INTEGER NOT NULL DEFAULT 0);");
case 4: formatex(szQuery, charsmax(szQuery), "CREATE TABLE IF NOT EXISTS `player_progression` (`player_id` INTEGER NOT NULL PRIMARY KEY, `xp` INTEGER NOT NULL DEFAULT 0, `level` INTEGER NOT NULL DEFAULT 1, `cases` INTEGER NOT NULL DEFAULT 1, `cash` INTEGER NOT NULL DEFAULT 1000);");
case 5: formatex(szQuery, charsmax(szQuery), "ALTER TABLE `player_progression` ADD COLUMN `cash` INTEGER NOT NULL DEFAULT 1000;");
case 6: formatex(szQuery, charsmax(szQuery), "CREATE TABLE IF NOT EXISTS `player_items` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `player_id` INTEGER NOT NULL, `skin_id` INTEGER NOT NULL, `is_stattrak` INTEGER NOT NULL DEFAULT 0, `st_kills` INTEGER NOT NULL DEFAULT 0, `equipped_slot` INTEGER NOT NULL DEFAULT -1);");
case 7: formatex(szQuery, charsmax(szQuery), "CREATE TABLE IF NOT EXISTS `market_listings` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `seller_profile_id` INTEGER NOT NULL, `seller_name` VARCHAR(64) NOT NULL DEFAULT '', `item_db_id` INTEGER NOT NULL, `skin_id` INTEGER NOT NULL, `is_stattrak` INTEGER NOT NULL DEFAULT 0, `price` INTEGER NOT NULL);");
case 8: formatex(szQuery, charsmax(szQuery), "UPDATE `player_sessions` SET `session_end` = `session_start`, `duration` = 0 WHERE `session_end` = 0;");
default:
{
g_bDbReady = true;
server_print("[REHAB CORE] SQLite adatbazis kesz.");
ReloadMarketFromDb();
for (new i = 1; i != MAX_PLAYERS + 1; i++)
if (g_bConnected[i] && g_bAuthorized[i] && !g_bIdReady[i]) ResolvePlayerIdentity(i);
return;
}
}

new iData[1]; iData[0] = SQL_INIT;
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQuery, iData, sizeof(iData));
}

ReloadMarketFromDb()
{
if (!g_bDbReady) return;
new szQ[256], iData[3];
iData[0] = SQL_MARKET_LOAD; iData[1] = 0; iData[2] = 0;
formatex(szQ, charsmax(szQ), "SELECT `id`, `seller_profile_id`, `seller_name`, `item_db_id`, `skin_id`, `is_stattrak`, `price` FROM `market_listings` ORDER BY `price` ASC LIMIT %d;", MAX_MARKET);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQ, iData, sizeof(iData));
}
stock ReloadTop10FromDb() {
    if (!g_bDbReady || g_hDbTuple == Empty_Handle) return
    new szQuery[512]
    formatex(szQuery, charsmax(szQuery),
        "SELECT p.display_name, s.kills FROM player_stats s JOIN players p ON p.id = s.player_id ORDER BY s.kills DESC LIMIT 10;")
    SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQuery, _, SQL_TOP_KILLS)
}

public SqlQueryHandler(failstate, Handle:query, error[], error_code, data[], data_size, Float:queue_time)
{
new iType = data[0];
if (iType == SQL_INIT) { g_iDbInitStep++; DbInitStep(); return; }
if (failstate != TQUERY_SUCCESS) { log_amx("[REHAB CORE] SQL hiba (%d): %s", error_code, error); return; }

if (iType == SQL_MARKET_LOAD)
{
g_iMktCount = 0;
while (SQL_MoreResults(query) && MAX_MARKET > g_iMktCount)
{
new m = g_iMktCount;
g_iMktId[m]            = SQL_ReadResult(query, 0);
g_iMktSellerProfile[m] = SQL_ReadResult(query, 1);
SQL_ReadResult(query, 2, g_szMktSellerName[m], charsmax(g_szMktSellerName[]));
g_iMktItemDbId[m]      = SQL_ReadResult(query, 3);
g_iMktSkinId[m]        = SQL_ReadResult(query, 4);
g_bMktStatTrak[m]      = bool:(SQL_ReadResult(query, 5) != 0);
g_iMktPrice[m]         = SQL_ReadResult(query, 6);
g_iMktCount++;
SQL_NextRow(query);
}
return;
}

if (iType == SQL_IGNORE || data_size == 1) return;
new id = data[1], iGen = data[2];
if (id == 0 || id > MAX_PLAYERS || !g_bConnected[id] || iGen != g_iGen[id]) return;

if (iType == SQL_PROFILE_INSERT)
{
new szEscId[320], szQuery[512];
SQL_QuoteString(Empty_Handle, szEscId, charsmax(szEscId), g_szIdValue[id]);
formatex(szQuery, charsmax(szQuery), "SELECT `id` FROM `players` WHERE `primary_identity` = '%s' LIMIT 1;", szEscId);
new iNext[3]; iNext[0] = SQL_PROFILE_SELECT; iNext[1] = id; iNext[2] = iGen;
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQuery, iNext, sizeof(iNext));
}
else if (iType == SQL_PROFILE_SELECT)
{
if (SQL_NumResults(query) == 0) return;
g_iProfileId[id] = SQL_ReadResult(query, 0);
if (g_iProfileId[id] == 0) return;

new szEscId[320], szQuery[512], szTypeName[12];
SQL_QuoteString(Empty_Handle, szEscId, charsmax(szEscId), g_szIdValue[id]);
GetIdTypeName(g_iIdType[id], szTypeName, charsmax(szTypeName));
formatex(szQuery, charsmax(szQuery), "INSERT OR IGNORE INTO `player_identities` (`player_id`, `identity_type`, `identity_value`, `created_at`) VALUES (%d, '%s', '%s', %d);", g_iProfileId[id], szTypeName, szEscId, get_systime());
new iNext[3]; iNext[0] = SQL_IDENTITY_LINK; iNext[1] = id; iNext[2] = iGen;
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQuery, iNext, sizeof(iNext));
}
else if (iType == SQL_IDENTITY_LINK)
{
g_bIdReady[id] = true;
new iNow = get_systime(); g_iSessionStart[id] = iNow;
new szQuery[320], iIgnore[1]; iIgnore[0] = SQL_IGNORE;
formatex(szQuery, charsmax(szQuery), "INSERT INTO `player_sessions` (`player_id`, `session_start`, `session_end`, `duration`) VALUES (%d, %d, 0, 0);", g_iProfileId[id], iNow);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQuery, iIgnore, sizeof(iIgnore));
formatex(szQuery, charsmax(szQuery), "INSERT OR IGNORE INTO `player_progression` (`player_id`, `xp`, `level`, `cases`, `cash`) VALUES (%d, 0, 1, 1, 1000);", g_iProfileId[id]);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQuery, iIgnore, sizeof(iIgnore));

new szLoadQuery[896], iLoadData[3];
iLoadData[0] = SQL_STATS_LOAD; iLoadData[1] = id; iLoadData[2] = iGen;
formatex(szLoadQuery, charsmax(szLoadQuery),
"SELECT COALESCE((SELECT `kills` FROM `player_stats` WHERE `player_id` = %d), 0), COALESCE((SELECT `deaths` FROM `player_stats` WHERE `player_id` = %d), 0), COALESCE((SELECT `suicides` FROM `player_stats` WHERE `player_id` = %d), 0), COALESCE((SELECT SUM(`duration`) FROM `player_sessions` WHERE `player_id` = %d), 0), COALESCE((SELECT `xp` FROM `player_progression` WHERE `player_id` = %d), 0), COALESCE((SELECT `level` FROM `player_progression` WHERE `player_id` = %d), 1), COALESCE((SELECT `cases` FROM `player_progression` WHERE `player_id` = %d), 1), COALESCE((SELECT `cash` FROM `player_progression` WHERE `player_id` = %d), 1000);",
g_iProfileId[id], g_iProfileId[id], g_iProfileId[id], g_iProfileId[id], g_iProfileId[id], g_iProfileId[id], g_iProfileId[id], g_iProfileId[id]);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szLoadQuery, iLoadData, sizeof(iLoadData));
}
else if (iType == SQL_STATS_LOAD)
{
if (SQL_NumResults(query) > 0)
{
g_iDbKills[id] = SQL_ReadResult(query, 0);
g_iDbDeaths[id] = SQL_ReadResult(query, 1);
g_iDbSuicides[id] = SQL_ReadResult(query, 2);
g_iDbPlaytime[id] = SQL_ReadResult(query, 3);
g_iXp[id] = SQL_ReadResult(query, 4);
g_iLevel[id] = max(1, SQL_ReadResult(query, 5));
g_iCases[id] = SQL_ReadResult(query, 6);
g_iCash[id] = clamp(SQL_ReadResult(query, 7), 0, MAX_CASH);
SyncPlayerCashHud(id);
}

new szInvQuery[256], iInvData[3];
iInvData[0] = SQL_INVENTORY_LOAD; iInvData[1] = id; iInvData[2] = iGen;
formatex(szInvQuery, charsmax(szInvQuery), "SELECT `id`, `skin_id`, `is_stattrak`, `st_kills`, `equipped_slot` FROM `player_items` WHERE `player_id` = %d ORDER BY `id` ASC LIMIT %d;", g_iProfileId[id], MAX_INV_ITEMS);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szInvQuery, iInvData, sizeof(iInvData));
}
else if (iType == SQL_INVENTORY_LOAD)
{
g_iInvCount[id] = 0;
for (new s = 0; s != MAX_EQUIP_SLOTS; s++) g_iEquippedItemIdx[id][s] = -1;

while (SQL_MoreResults(query) && MAX_INV_ITEMS > g_iInvCount[id])
{
new idx = g_iInvCount[id];
g_iItemDbId[id][idx]     = SQL_ReadResult(query, 0);
g_iItemSkinId[id][idx]   = SQL_ReadResult(query, 1);
g_bItemStatTrak[id][idx] = bool:(SQL_ReadResult(query, 2) != 0);
g_iItemStKills[id][idx]  = SQL_ReadResult(query, 3);

new iSlot = SQL_ReadResult(query, 4);
if (iSlot >= 0 && MAX_EQUIP_SLOTS > iSlot)
g_iEquippedItemIdx[id][iSlot] = idx;

g_iInvCount[id]++;
SQL_NextRow(query);
}
}
else if (iType == SQL_ITEM_INSERTED)
	{
		new idx = data[3];
		if (idx >= 0 && MAX_INV_ITEMS > idx && SQL_NumResults(query) > 0)
			g_iItemDbId[id][idx] = SQL_ReadResult(query, 0);
	}
}

public client_connect(id)
{
if (id == 0 || id > MAX_PLAYERS) return;
g_iGen[id]++;
g_bConnected[id] = false; g_bAuthorized[id] = false; g_bAlive[id] = false; g_bIdReady[id] = false;
g_iProfileId[id] = 0; g_iIdType[id] = IDENTITY_NONE;
g_szName[id][0] = 0; g_szAuth[id][0] = 0; g_szIdValue[id][0] = 0;
g_iDbKills[id] = 0; g_iDbDeaths[id] = 0; g_iDbSuicides[id] = 0; g_iDbPlaytime[id] = 0;
g_iXp[id] = 0; g_iLevel[id] = 1; g_iCases[id] = 1; g_iCash[id] = 1000; g_iRoundFrags[id] = 0;
g_iSessionStart[id] = 0; g_iLastSession[id] = 0; g_iInvCount[id] = 0; g_iActiveStKills[id] = -1;

for (new i = 0; i != MAX_INV_ITEMS; i++) { g_iItemDbId[id][i] = 0; g_iItemSkinId[id][i] = -1; g_bItemStatTrak[id][i] = false; g_iItemStKills[id][i] = 0; }
for (new s = 0; s != MAX_EQUIP_SLOTS; s++) g_iEquippedItemIdx[id][s] = -1;
}

public client_putinserver(id)
{
if (id == 0 || id > MAX_PLAYERS) return;
g_bConnected[id] = true;
get_user_name(id, g_szName[id], charsmax(g_szName[]));
SyncPlayerCashHud(id);
if (g_bAuthorized[id] && g_bDbReady && !g_bIdReady[id]) ResolvePlayerIdentity(id);
}

public client_authorized(id, const auth_id[])
{
if (id == 0 || id > MAX_PLAYERS) return;
copy(g_szAuth[id], charsmax(g_szAuth[]), auth_id);
g_bAuthorized[id] = true;
if (g_bConnected[id] && g_bDbReady && !g_bIdReady[id]) ResolvePlayerIdentity(id);
}

public client_disconnected(id)
{
if (id == 0 || id > MAX_PLAYERS) return;
if (g_bDbReady && g_bIdReady[id] && g_iProfileId[id] > 0 && g_iSessionStart[id] > 0)
{
new iEnd = get_systime(), iDur = max(0, iEnd - g_iSessionStart[id]);
g_iLastSession[id] = iDur;
new szQuery[320], iIgnore[1]; iIgnore[0] = SQL_IGNORE;
formatex(szQuery, charsmax(szQuery), "UPDATE `player_sessions` SET `session_end` = %d, `duration` = %d WHERE `player_id` = %d AND `session_start` = %d AND `session_end` = 0;", iEnd, iDur, g_iProfileId[id], g_iSessionStart[id]);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQuery, iIgnore, sizeof(iIgnore));
}
g_iGen[id] += 1;
	g_bConnected[id] = false;
	g_bAuthorized[id] = false;
	g_bAlive[id] = false;
	g_bIdReady[id] = false;
	g_iProfileId[id] = 0;
	g_iSessionStart[id] = 0;
}

ResolvePlayerIdentity(id)
{
new szIp[32]; get_user_ip(id, szIp, charsmax(szIp), 1);
if (equal(g_szAuth[id], "BOT") || equal(g_szAuth[id], "HLTV") || equal(g_szAuth[id], "STEAM_ID_PENDING") || equal(g_szAuth[id], "VALVE_ID_PENDING") || equal(g_szAuth[id], "STEAM_ID_LAN") || equal(g_szAuth[id], "VALVE_ID_LAN") || equal(g_szAuth[id], "UNKNOWN") || !g_szAuth[id][0])
{
if (!szIp[0] || !g_szName[id][0]) return;
g_iIdType[id] = IDENTITY_LAN; formatex(g_szIdValue[id], charsmax(g_szIdValue[]), "LAN:%s:%s", szIp, g_szName[id]);
}
else if (containi(g_szAuth[id], "STEAM_") == 0) { g_iIdType[id] = IDENTITY_STEAM; formatex(g_szIdValue[id], charsmax(g_szIdValue[]), "STEAM:%s", g_szAuth[id]); }
else if (containi(g_szAuth[id], "VALVE_") == 0) { g_iIdType[id] = IDENTITY_VALVE; formatex(g_szIdValue[id], charsmax(g_szIdValue[]), "VALVE:%s", g_szAuth[id]); }
else { g_iIdType[id] = IDENTITY_LAN; formatex(g_szIdValue[id], charsmax(g_szIdValue[]), "LAN:%s:%s", szIp, g_szName[id]); }

new szEscId[320], szEscName[130], szQuery[768];
SQL_QuoteString(Empty_Handle, szEscId, charsmax(szEscId), g_szIdValue[id]);
SQL_QuoteString(Empty_Handle, szEscName, charsmax(szEscName), g_szName[id]);
new iNow = get_systime();
formatex(szQuery, charsmax(szQuery), "INSERT OR IGNORE INTO `players` (`primary_identity`, `display_name`, `created_at`, `last_seen`) VALUES ('%s', '%s', %d, %d);", szEscId, szEscName, iNow, iNow);
new iData[3]; iData[0] = SQL_PROFILE_INSERT; iData[1] = id; iData[2] = g_iGen[id];
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQuery, iData, sizeof(iData));
}

GetIdTypeName(iType, szOut[], iLen)
{
switch (iType)
{
case IDENTITY_STEAM: copy(szOut, iLen, "STEAM");
case IDENTITY_VALVE: copy(szOut, iLen, "VALVE");
case IDENTITY_LAN: copy(szOut, iLen, "LAN");
default: copy(szOut, iLen, "NONE");
}
}

public fw_CoreSpawn_Post(id) { if (id > 0 && id <= MAX_PLAYERS && g_bConnected[id] && is_user_alive(id)) { g_bAlive[id] = true; SyncPlayerCashHud(id); } }
public Event_CoreNewRound() { for (new i = 1; i != MAX_PLAYERS + 1; i++) g_iRoundFrags[i] = 0; }
public Event_TwinWin() { RewardRoundEnd(1); }
public Event_CtWin() { RewardRoundEnd(2); }

RewardRoundEnd(iWinTeam)
{
new iTopPlayer = 0, iTopFrags = 1;
for (new i = 1; i != MAX_PLAYERS + 1; i++)
{
if (!IsPlayerOk(i) || is_user_bot(i)) continue;
if (g_iRoundFrags[i] >= iTopFrags) { iTopFrags = g_iRoundFrags[i]; iTopPlayer = i; }
if (get_user_team(i) == iWinTeam)
{
new iWinCash = is_user_alive(i) ? 1200 : 800;
g_iCash[i] = clamp(g_iCash[i] + iWinCash, 0, MAX_CASH);
SyncPlayerCashHud(i); SaveDbProgression(i);
client_print_color(i, print_team_default, "^1[^4REHAB^1] ^3Korgyozelem jutalom: ^4+$%d", iWinCash);
}
}
if (iTopPlayer > 0 && iTopFrags >= 2)
{
g_iCash[iTopPlayer] = clamp(g_iCash[iTopPlayer] + 1000, 0, MAX_CASH);
SyncPlayerCashHud(iTopPlayer); SaveDbProgression(iTopPlayer);
client_print_color(0, iTopPlayer, "^1[^4REHAB^1] ^3Kor MVP: ^4%s ^1(%d oles) ^3+$1000^1!", g_szName[iTopPlayer], iTopFrags);
}
}

GetSlotFromDeathWpn(const szWpn[])
{
if (equal(szWpn, "ak47")) return 0;
if (equal(szWpn, "m4a1")) return 1;
if (equal(szWpn, "awp")) return 2;
if (equal(szWpn, "scout")) return 3;
if (equal(szWpn, "mp5navy")) return 4;
if (equal(szWpn, "deagle")) return 5;
if (equal(szWpn, "usp")) return 6;
if (equal(szWpn, "fiveseven")) return 7;
if (containi(szWpn, "knife") != -1) return 8;
if (containi(szWpn, "grenade") != -1) return 9;
return -1;
}

public Event_CoreDeathMsg()
{
new attacker = read_data(1), victim = read_data(2), bool:bHeadshot = bool:read_data(3), szWeapon[24];
read_data(4, szWeapon, charsmax(szWeapon));
if (victim == 0 || victim > MAX_PLAYERS || !g_bConnected[victim]) return;

g_bAlive[victim] = false; g_iDbDeaths[victim]++;
if (attacker == victim) { g_iDbSuicides[victim]++; SaveDbStats(victim, 0, 1, 1); return; }
SaveDbStats(victim, 0, 1, 0);

if (attacker > 0 && attacker <= MAX_PLAYERS && g_bConnected[attacker])
{
g_iDbKills[attacker]++; g_iRoundFrags[attacker]++;
SaveDbStats(attacker, 1, 0, 0);

new iSlot = GetSlotFromDeathWpn(szWeapon);
if (iSlot != -1)
{
new idx = g_iEquippedItemIdx[attacker][iSlot];
if (idx >= 0 && g_iInvCount[attacker] > idx && g_bItemStatTrak[attacker][idx])
{
g_iItemStKills[attacker][idx]++;
if (g_iActiveStKills[attacker] >= 0) g_iActiveStKills[attacker] = g_iItemStKills[attacker][idx];
if (g_bDbReady && g_iItemDbId[attacker][idx] > 0)
{
new szStQ[192], iIgnore[1]; iIgnore[0] = SQL_IGNORE;
formatex(szStQ, charsmax(szStQ), "UPDATE `player_items` SET `st_kills` = %d WHERE `id` = %d;", g_iItemStKills[attacker][idx], g_iItemDbId[attacker][idx]);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szStQ, iIgnore, sizeof(iIgnore));
}
}
}

new iXpGain = 15, iCashGain = 300;
if (bHeadshot) { iXpGain += 10; iCashGain += 150; }
if (containi(szWeapon, "knife") != -1) { iXpGain += 25; iCashGain += 450; }
g_iCash[attacker] = clamp(g_iCash[attacker] + iCashGain, 0, MAX_CASH);
SyncPlayerCashHud(attacker);
AwardPlayerXp(attacker, iXpGain);

if (20 > random(100))
		{
			g_iCases[attacker]++; SaveDbProgression(attacker);
			client_print_color(attacker, print_team_default, "^1[^4REHAB^1] ^3Talaltal egy ^4REHAB Ladat^3! (Osszes: ^4%d^3)", g_iCases[attacker]);
		}
	}
}

AwardPlayerXp(id, iAmount)
{
g_iXp[id] += iAmount;
new iNeeded = g_iLevel[id] * 250, bool:bLeveled = false;
while (g_iXp[id] >= iNeeded) { g_iXp[id] -= iNeeded; g_iLevel[id]++; g_iCases[id]++; iNeeded = g_iLevel[id] * 250; bLeveled = true; }
if (bLeveled) { client_print_color(0, id, "^1[^4REHAB^1] ^3%s ^1szintet lepett! Uj szint: ^4Lv.%d ^1(+1 Lada)", g_szName[id], g_iLevel[id]); client_cmd(id, "spk fvox/bell"); }
SaveDbProgression(id);
}

SaveDbProgression(id)
{
if (!g_bDbReady || !g_bIdReady[id] || g_iProfileId[id] == 0) return;
new szQuery[448], iIgnore[1]; iIgnore[0] = SQL_IGNORE;
formatex(szQuery, charsmax(szQuery), "INSERT INTO `player_progression` (`player_id`, `xp`, `level`, `cases`, `cash`) VALUES (%d, %d, %d, %d, %d) ON CONFLICT(`player_id`) DO UPDATE SET `xp` = %d, `level` = %d, `cases` = %d, `cash` = %d;", g_iProfileId[id], g_iXp[id], g_iLevel[id], g_iCases[id], g_iCash[id], g_iXp[id], g_iLevel[id], g_iCases[id], g_iCash[id]);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQuery, iIgnore, sizeof(iIgnore));
}

SaveDbStats(id, iKills, iDeaths, iSuicides)
{
if (!g_bDbReady || !g_bIdReady[id] || g_iProfileId[id] == 0) return;
new szQuery[512], iIgnore[1]; iIgnore[0] = SQL_IGNORE;
formatex(szQuery, charsmax(szQuery), "INSERT INTO `player_stats` (`player_id`, `kills`, `deaths`, `suicides`) VALUES (%d, %d, %d, %d) ON CONFLICT(`player_id`) DO UPDATE SET `kills` = `kills` + excluded.`kills`, `deaths` = `deaths` + excluded.`deaths`, `suicides` = `suicides` + excluded.`suicides`;", g_iProfileId[id], iKills, iDeaths, iSuicides);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQuery, iIgnore, sizeof(iIgnore));
}
public Cmd_GiveCase(id, level, cid)
{
if (!cmd_access(id, level, cid, 3)) return PLUGIN_HANDLED;
new szTarget[32], szAmt[8]; read_argv(1, szTarget, charsmax(szTarget)); read_argv(2, szAmt, charsmax(szAmt));
new iTarget = cmd_target(id, szTarget, 2); if (!iTarget) return PLUGIN_HANDLED;
new iAdd = max(1, str_to_num(szAmt)); g_iCases[iTarget] += iAdd; SaveDbProgression(iTarget);
client_print_color(iTarget, print_team_default, "^1[^4REHAB^1] ^3Kaptal ^4%d db ladat ^3egy admintol!", iAdd);
console_print(id, "[REHAB] %d lada hozzaadva: %s", iAdd, g_szName[iTarget]);
return PLUGIN_HANDLED;
}

public Cmd_GiveCash(id, level, cid)
{
if (!cmd_access(id, level, cid, 3)) return PLUGIN_HANDLED;
new szTarget[32], szAmt[12]; read_argv(1, szTarget, charsmax(szTarget)); read_argv(2, szAmt, charsmax(szAmt));
new iTarget = cmd_target(id, szTarget, 2); if (!iTarget) return PLUGIN_HANDLED;
new iAdd = max(1, str_to_num(szAmt));
g_iCash[iTarget] = clamp(g_iCash[iTarget] + iAdd, 0, MAX_CASH);
SyncPlayerCashHud(iTarget); SaveDbProgression(iTarget);
client_print_color(iTarget, print_team_default, "^1[^4REHAB^1] ^3Kaptal ^4$%d ^3penzt egy admintol!", iAdd);
console_print(id, "[REHAB] $%d hozzaadva: %s", iAdd, g_szName[iTarget]);
return PLUGIN_HANDLED;
}

public Cmd_Say(id)
{
if (!IsPlayerOk(id)) return PLUGIN_HANDLED;
new szMsg[192]; read_args(szMsg, charsmax(szMsg)); remove_quotes(szMsg); trim(szMsg);
if (!szMsg[0]) return PLUGIN_HANDLED;
if (szMsg[0] == '/') return PLUGIN_CONTINUE;
client_print_color(0, id, "^1[^4Lv.%d^1] ^3%s^1: %s", g_iLevel[id], g_szName[id], szMsg);
return PLUGIN_HANDLED;
}

public Cmd_SayTeam(id)
{
if (!IsPlayerOk(id)) return PLUGIN_HANDLED;
new szMsg[192], szOut[256]; read_args(szMsg, charsmax(szMsg)); remove_quotes(szMsg); trim(szMsg);
if (!szMsg[0]) return PLUGIN_HANDLED;
if (szMsg[0] == '/') return PLUGIN_CONTINUE;
formatex(szOut, charsmax(szOut), "^1[^4CSAPAT ^1| ^4Lv.%d^1] ^3%s^1: %s", g_iLevel[id], g_szName[id], szMsg);
SendTeamChat(id, szOut);
return PLUGIN_HANDLED;
}

SendTeamChat(id, const szMsg[])
{
new iTeam = get_user_team(id), iPlayers[32], iNum; get_players(iPlayers, iNum, "ch");
for (new i = 0; i != iNum; i++) if (get_user_team(iPlayers[i]) == iTeam) client_print_color(iPlayers[i], id, "%s", szMsg);
}

public Task_MaintainBots()
{
if (!get_pcvar_num(g_pBotEnabled)) return;
new iDesired = clamp(get_pcvar_num(g_pBotCount), 0, MAX_SPEC_BOTS);
for (new i = 0; i != iDesired; i++) if (FindSpecBot(g_iBotUserIds[i]) == 0) { g_iBotUserIds[i] = 0; CreateSpecBot(i); }
for (new i = iDesired; i != MAX_SPEC_BOTS; i++) if (g_iBotUserIds[i] > 0) RemoveSpecBot(i);
}

CreateSpecBot(iSlot)
{
new szName[32], szReject[128]; get_pcvar_string(g_pBotNames[iSlot], szName, charsmax(szName));
if (!szName[0]) formatex(szName, charsmax(szName), "[REHAB] Spectator %d", iSlot + 1);
new iBot = engfunc(EngFunc_CreateFakeClient, szName); if (!iBot || !pev_valid(iBot)) return 0;
dllfunc(MetaFunc_CallGameEntity, "player", iBot);
set_pev(iBot, pev_flags, pev(iBot, pev_flags) | FL_FAKECLIENT);
set_user_info(iBot, "*bot", "1"); set_user_info(iBot, "rate", "3500"); set_user_info(iBot, "cl_updaterate", "25"); set_user_info(iBot, "cl_lw", "1"); set_user_info(iBot, "cl_lc", "1");
dllfunc(DLLFunc_ClientConnect, iBot, szName, "127.0.0.1", szReject); dllfunc(DLLFunc_ClientPutInServer, iBot);
if (!is_user_connected(iBot)) return 0;
g_iBotUserIds[iSlot] = get_user_userid(iBot); set_task(0.5, "Task_SetBotSpec", iBot); return iBot;
}

public Task_SetBotSpec(iBot) { if (is_user_connected(iBot) && is_user_bot(iBot)) cs_set_user_team(iBot, CS_TEAM_SPECTATOR); }

FindSpecBot(iUserId)
{
if (iUserId == 0) return 0;
new iPlayers[32], iNum; get_players(iPlayers, iNum, "dh");
for (new i = 0; i != iNum; i++)
if (get_user_userid(iPlayers[i]) == iUserId) return iPlayers[i];
return 0;
}

RemoveSpecBot(iSlot)
{
new iBot = FindSpecBot(g_iBotUserIds[iSlot]);
if (iBot > 0) { server_cmd("kick #%d", get_user_userid(iBot)); server_exec(); }
g_iBotUserIds[iSlot] = 0;
}

public Task_Advertisement()
{
	if (!get_pcvar_num(g_pAdsEnabled)) return;
	new iValid[MAX_ADS], iCount, szAd[192];
	for (new i = 0; i != MAX_ADS; i++)
	{
		if (!g_pAds[i]) continue;
		get_pcvar_string(g_pAds[i], szAd, charsmax(szAd));
		if (szAd[0]) iValid[iCount++] = i;
	}
	if (iCount == 0) return;
	new iPick = iValid[0];
	if (iCount > 1) { do { iPick = iValid[random(iCount)]; } while (iPick == g_iLastAd); }
	g_iLastAd = iPick;
	get_pcvar_string(g_pAds[iPick], szAd, charsmax(szAd));
	client_print_color(0, print_team_default, "^1[^4REHAB^1] ^3%s", szAd);
}

public Cmd_ServerInfo(id, level, cid) { if (cmd_access(id, level, cid, 1)) console_print(id, "REHAB Core v%s", PLUGIN_VERSION); return PLUGIN_HANDLED; }
public Cmd_SpecReload(id, level, cid) { if (cmd_access(id, level, cid, 1)) { for (new i = 0; i != MAX_SPEC_BOTS; i++) RemoveSpecBot(i); set_task(1.0, "Task_MaintainBots", TASK_SPEC_BOTS); } return PLUGIN_HANDLED; }
public Cmd_SpecStatus(id, level, cid) { if (cmd_access(id, level, cid, 1)) for (new i = 0; i != MAX_SPEC_BOTS; i++) console_print(id, "Slot %d: %s", i + 1, FindSpecBot(g_iBotUserIds[i]) > 0 ? "AKTIV" : "URES"); return PLUGIN_HANDLED; }
public Cmd_SpecAd(id, level, cid) { if (cmd_access(id, level, cid, 1)) Task_Advertisement(); return PLUGIN_HANDLED; }
bool:IsPlayerOk(id) { return (id > 0 && id <= MAX_PLAYERS && g_bConnected[id]); }

RemoveInvSlotLocal(id, idx)
{
for (new s = 0; s != MAX_EQUIP_SLOTS; s++)
{
if (g_iEquippedItemIdx[id][s] == idx) g_iEquippedItemIdx[id][s] = -1;
else if (g_iEquippedItemIdx[id][s] > idx) g_iEquippedItemIdx[id][s]--;
}
for (new i = idx; i != g_iInvCount[id] - 1; i++)
{
g_iItemDbId[id][i]     = g_iItemDbId[id][i + 1];
g_iItemSkinId[id][i]   = g_iItemSkinId[id][i + 1];
g_bItemStatTrak[id][i] = g_bItemStatTrak[id][i + 1];
g_iItemStKills[id][i]  = g_iItemStKills[id][i + 1];
}
g_iInvCount[id]--;
}

public Native_DbReady(p, n) { return g_bDbReady ? 1 : 0; }
public Native_IdReady(p, n) { new id = get_param(1); return IsPlayerOk(id) ? (g_bIdReady[id] ? 1 : 0) : 0; }
public Native_IdProfile(p, n) { new id = get_param(1); return (IsPlayerOk(id) && g_bIdReady[id]) ? g_iProfileId[id] : 0; }
public Native_IdType(p, n) { new id = get_param(1); return (IsPlayerOk(id) && g_bIdReady[id]) ? g_iIdType[id] : IDENTITY_NONE; }
public Native_IsConnected(p, n) { return IsPlayerOk(get_param(1)) ? 1 : 0; }
public Native_IsAuthorized(p, n) { new id = get_param(1); return IsPlayerOk(id) ? (g_bAuthorized[id] ? 1 : 0) : 0; }
public Native_IsAlive(p, n) { new id = get_param(1); return IsPlayerOk(id) ? (g_bAlive[id] ? 1 : 0) : 0; }
public Native_GetTeam(p, n) { new id = get_param(1); return IsPlayerOk(id) ? get_user_team(id) : 0; }
public Native_GetKills(p, n) { new id = get_param(1); return IsPlayerOk(id) ? g_iDbKills[id] : 0; }
public Native_GetDeaths(p, n) { new id = get_param(1); return IsPlayerOk(id) ? g_iDbDeaths[id] : 0; }
public Native_GetSuicides(p, n) { new id = get_param(1); return IsPlayerOk(id) ? g_iDbSuicides[id] : 0; }
public Native_GetSessionTime(p, n) { new id = get_param(1); return (!IsPlayerOk(id) || g_iSessionStart[id] == 0) ? 0 : max(0, get_systime() - g_iSessionStart[id]); }
public Native_GetLastSessionTime(p, n) { new id = get_param(1); return (id > 0 && id <= MAX_PLAYERS) ? g_iLastSession[id] : 0; }
public Native_GetPlaytime(p, n) { new id = get_param(1); if (!IsPlayerOk(id)) return 0; return g_iDbPlaytime[id] + ((g_iSessionStart[id] > 0) ? max(0, get_systime() - g_iSessionStart[id]) : 0); }

public Native_GetXp(p, n) { new id = get_param(1); return IsPlayerOk(id) ? g_iXp[id] : 0; }
public Native_GetLevel(p, n) { new id = get_param(1); return IsPlayerOk(id) ? g_iLevel[id] : 1; }
public Native_GetCases(p, n) { new id = get_param(1); return IsPlayerOk(id) ? g_iCases[id] : 0; }
public Native_AddCases(p, n) { new id = get_param(1); if (!IsPlayerOk(id)) return 0; g_iCases[id] = max(0, g_iCases[id] + get_param(2)); SaveDbProgression(id); return g_iCases[id]; }
public Native_GetCash(p, n) { new id = get_param(1); return IsPlayerOk(id) ? g_iCash[id] : 0; }
public Native_AddCash(p, n)
{
new id = get_param(1);
if (!IsPlayerOk(id)) return 0;
g_iCash[id] = clamp(g_iCash[id] + get_param(2), 0, MAX_CASH);
SyncPlayerCashHud(id);
SaveDbProgression(id);
return g_iCash[id];
}

public Native_GetInvCount(p, n) { new id = get_param(1); return IsPlayerOk(id) ? g_iInvCount[id] : 0; }
public Native_GetItemDbId(p, n) { new id = get_param(1), idx = get_param(2); return (IsPlayerOk(id) && idx >= 0 && g_iInvCount[id] > idx) ? g_iItemDbId[id][idx] : 0; }
public Native_GetItemSkin(p, n) { new id = get_param(1), idx = get_param(2); return (IsPlayerOk(id) && idx >= 0 && g_iInvCount[id] > idx) ? g_iItemSkinId[id][idx] : -1; }
public Native_IsItemStatTrak(p, n) { new id = get_param(1), idx = get_param(2); return (IsPlayerOk(id) && idx >= 0 && g_iInvCount[id] > idx) ? (g_bItemStatTrak[id][idx] ? 1 : 0) : 0; }
public Native_GetItemStKills(p, n) { new id = get_param(1), idx = get_param(2); return (IsPlayerOk(id) && idx >= 0 && g_iInvCount[id] > idx) ? g_iItemStKills[id][idx] : 0; }
public Native_GetEquippedIdx(p, n) { new id = get_param(1), slot = get_param(2); return (IsPlayerOk(id) && slot >= 0 && MAX_EQUIP_SLOTS > slot) ? g_iEquippedItemIdx[id][slot] : -1; }
public Native_SetActiveSt(p, n) { new id = get_param(1); if (IsPlayerOk(id)) g_iActiveStKills[id] = get_param(2); return 1; }
public Native_GetActiveSt(p, n) { new id = get_param(1); return IsPlayerOk(id) ? g_iActiveStKills[id] : -1; }
public Native_GrantItem(p, n)
{
new id = get_param(1), iSkin = get_param(2), bool:bSt = bool:(get_param(3) != 0);
if (!IsPlayerOk(id) || g_iInvCount[id] >= MAX_INV_ITEMS) return -1;
new idx = g_iInvCount[id];
g_iItemDbId[id][idx] = 0; g_iItemSkinId[id][idx] = iSkin; g_bItemStatTrak[id][idx] = bSt; g_iItemStKills[id][idx] = 0;
g_iInvCount[id]++;
if (g_bDbReady && g_bIdReady[id] && g_iProfileId[id] > 0)
{
new szQ[320], iData[4];
iData[0] = SQL_ITEM_INSERTED; iData[1] = id; iData[2] = g_iGen[id]; iData[3] = idx;
formatex(szQ, charsmax(szQ), "INSERT INTO `player_items` (`player_id`, `skin_id`, `is_stattrak`, `st_kills`, `equipped_slot`) VALUES (%d, %d, %d, 0, -1); SELECT last_insert_rowid();", g_iProfileId[id], iSkin, bSt ? 1 : 0);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQ, iData, sizeof(iData));
}
return idx;
}

public Native_RemoveItem(p, n)
{
new id = get_param(1), idx = get_param(2);
if (!IsPlayerOk(id) || idx == -1 || idx >= g_iInvCount[id]) return 0;
new iDbId = g_iItemDbId[id][idx];
RemoveInvSlotLocal(id, idx);
if (g_bDbReady && iDbId > 0)
{
new szQ[128], iIgnore[1]; iIgnore[0] = SQL_IGNORE;
formatex(szQ, charsmax(szQ), "DELETE FROM `player_items` WHERE `id` = %d;", iDbId);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQ, iIgnore, sizeof(iIgnore));
}
return 1;
}

public Native_TransferItem(p, n)
{
new fromId = get_param(1), toId = get_param(2), idx = get_param(3);
if (!IsPlayerOk(fromId) || !IsPlayerOk(toId) || idx == -1 || idx >= g_iInvCount[fromId] || g_iInvCount[toId] >= MAX_INV_ITEMS) return 0;
new iDbId = g_iItemDbId[fromId][idx], iSkin = g_iItemSkinId[fromId][idx], bool:bSt = g_bItemStatTrak[fromId][idx];
RemoveInvSlotLocal(fromId, idx);

new toIdx = g_iInvCount[toId];
g_iItemDbId[toId][toIdx] = iDbId; g_iItemSkinId[toId][toIdx] = iSkin; g_bItemStatTrak[toId][toIdx] = bSt; g_iItemStKills[toId][toIdx] = 0;
g_iInvCount[toId]++;

if (g_bDbReady && iDbId > 0 && g_iProfileId[toId] > 0)
{
new szQ[256], iIgnore[1]; iIgnore[0] = SQL_IGNORE;
formatex(szQ, charsmax(szQ), "UPDATE `player_items` SET `player_id` = %d, `st_kills` = 0, `equipped_slot` = -1 WHERE `id` = %d;", g_iProfileId[toId], iDbId);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQ, iIgnore, sizeof(iIgnore));
}
return 1;
}

public Native_SetEquippedIdx(p, n)
{
new id = get_param(1), slot = get_param(2), idx = get_param(3);
if (!IsPlayerOk(id) || slot == -1 || slot >= MAX_EQUIP_SLOTS) return 0;
g_iEquippedItemIdx[id][slot] = idx;
if (g_bDbReady && g_bIdReady[id] && g_iProfileId[id] > 0)
{
new szQ[256], iIgnore[1]; iIgnore[0] = SQL_IGNORE;
formatex(szQ, charsmax(szQ), "UPDATE `player_items` SET `equipped_slot` = -1 WHERE `player_id` = %d AND `equipped_slot` = %d;", g_iProfileId[id], slot);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQ, iIgnore, sizeof(iIgnore));
if (idx >= 0 && g_iInvCount[id] > idx && g_iItemDbId[id][idx] > 0)
{
formatex(szQ, charsmax(szQ), "UPDATE `player_items` SET `equipped_slot` = %d WHERE `id` = %d;", slot, g_iItemDbId[id][idx]);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQ, iIgnore, sizeof(iIgnore));
}
}
return 1;
}

public Native_MktCount(p, n) { return g_iMktCount; }
public Native_MktGetId(p, n) { new m = get_param(1); return (m >= 0 && g_iMktCount > m) ? g_iMktId[m] : 0; }
public Native_MktGetSkin(p, n) { new m = get_param(1); return (m >= 0 && g_iMktCount > m) ? g_iMktSkinId[m] : -1; }
public Native_MktIsStatTrak(p, n) { new m = get_param(1); return (m >= 0 && g_iMktCount > m) ? (g_bMktStatTrak[m] ? 1 : 0) : 0; }
public Native_MktGetPrice(p, n) { new m = get_param(1); return (m >= 0 && g_iMktCount > m) ? g_iMktPrice[m] : 0; }
public Native_MktIsMine(p, n) { new id = get_param(1), m = get_param(2); return (IsPlayerOk(id) && m >= 0 && g_iMktCount > m) ? (g_iMktSellerProfile[m] == g_iProfileId[id]) : 0; }
public Native_MktGetSeller(p, n) { new m = get_param(1), len = get_param(3); if (m == -1 || m >= g_iMktCount) { set_string(2, "", len); return 0; } set_string(2, g_szMktSellerName[m], len); return 1; }

public Native_MktListItem(p, n)
{
new id = get_param(1), idx = get_param(2), iPrice = clamp(get_param(3), 100, MAX_CASH);
if (!IsPlayerOk(id) || !g_bIdReady[id] || idx == -1 || idx >= g_iInvCount[id] || g_iMktCount >= MAX_MARKET) return 0;
new iDbId = g_iItemDbId[id][idx], iSkin = g_iItemSkinId[id][idx], bool:bSt = g_bItemStatTrak[id][idx];
if (iDbId == 0) return 0;
RemoveInvSlotLocal(id, idx);

new szEscName[80], szQ[384], iIgnore[1]; iIgnore[0] = SQL_IGNORE;
SQL_QuoteString(Empty_Handle, szEscName, charsmax(szEscName), g_szName[id]);
formatex(szQ, charsmax(szQ), "UPDATE `player_items` SET `player_id` = 0, `st_kills` = 0, `equipped_slot` = -1 WHERE `id` = %d;", iDbId);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQ, iIgnore, sizeof(iIgnore));
formatex(szQ, charsmax(szQ), "INSERT INTO `market_listings` (`seller_profile_id`, `seller_name`, `item_db_id`, `skin_id`, `is_stattrak`, `price`) VALUES (%d, '%s', %d, %d, %d, %d);", g_iProfileId[id], szEscName, iDbId, iSkin, bSt ? 1 : 0, iPrice);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQ, iIgnore, sizeof(iIgnore));
ReloadMarketFromDb();
return 1;
}

public Native_MktBuyItem(p, n)
{
new id = get_param(1), m = get_param(2);
if (!IsPlayerOk(id) || !g_bIdReady[id] || m == -1 || m >= g_iMktCount || g_iInvCount[id] >= MAX_INV_ITEMS) return 0;
new iListId = g_iMktId[m], iSellerProf = g_iMktSellerProfile[m], iDbId = g_iMktItemDbId[m];
new iSkin = g_iMktSkinId[m], bool:bSt = g_bMktStatTrak[m], iPrice = g_iMktPrice[m];
new bool:bMine = (iSellerProf == g_iProfileId[id]);

if (!bMine)
{
if (iPrice > g_iCash[id]) return -1;
g_iCash[id] -= iPrice;
SyncPlayerCashHud(id); SaveDbProgression(id);

new bool:bSellerOnline = false;
for (new i = 1; i != MAX_PLAYERS + 1; i++)
{
if (IsPlayerOk(i) && g_iProfileId[i] == iSellerProf)
{
g_iCash[i] = clamp(g_iCash[i] + iPrice, 0, MAX_CASH);
SyncPlayerCashHud(i); SaveDbProgression(i);
client_print_color(i, print_team_default, "^1[^4REHAB^1] ^3Eladtal egy skint a piacon! ^4+$%d", iPrice);
bSellerOnline = true; break;
}
}
if (!bSellerOnline && g_bDbReady)
{
new szPayQ[256], iIgnore[1]; iIgnore[0] = SQL_IGNORE;
formatex(szPayQ, charsmax(szPayQ), "UPDATE `player_progression` SET `cash` = MIN(%d, `cash` + %d) WHERE `player_id` = %d;", MAX_CASH, iPrice, iSellerProf);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szPayQ, iIgnore, sizeof(iIgnore));
}
}

new toIdx = g_iInvCount[id];
g_iItemDbId[id][toIdx] = iDbId; g_iItemSkinId[id][toIdx] = iSkin; g_bItemStatTrak[id][toIdx] = bSt; g_iItemStKills[id][toIdx] = 0;
g_iInvCount[id]++;

for (new i = m; i != g_iMktCount - 1; i++)
{
g_iMktId[i] = g_iMktId[i + 1]; g_iMktSellerProfile[i] = g_iMktSellerProfile[i + 1];
copy(g_szMktSellerName[i], charsmax(g_szMktSellerName[]), g_szMktSellerName[i + 1]);
g_iMktItemDbId[i] = g_iMktItemDbId[i + 1]; g_iMktSkinId[i] = g_iMktSkinId[i + 1];
g_bMktStatTrak[i] = g_bMktStatTrak[i + 1]; g_iMktPrice[i] = g_iMktPrice[i + 1];
}
g_iMktCount--;

if (g_bDbReady)
{
new szQ[256], iIgnore[1]; iIgnore[0] = SQL_IGNORE;
formatex(szQ, charsmax(szQ), "DELETE FROM `market_listings` WHERE `id` = %d;", iListId);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQ, iIgnore, sizeof(iIgnore));
formatex(szQ, charsmax(szQ), "UPDATE `player_items` SET `player_id` = %d, `st_kills` = 0, `equipped_slot` = -1 WHERE `id` = %d;", g_iProfileId[id], iDbId);
SQL_ThreadQuery(g_hDbTuple, "SqlQueryHandler", szQ, iIgnore, sizeof(iIgnore));
}
return bMine ? 2 : 1;
}

public Native_IdValue(p, n) { new id = get_param(1), iLen = get_param(3); if (!IsPlayerOk(id) || !g_bIdReady[id]) { set_string(2, "", iLen); return 0; } set_string(2, g_szIdValue[id], iLen); return 1; }
public Native_GetName(p, n) { new id = get_param(1), iLen = get_param(3); if (!IsPlayerOk(id)) { set_string(2, "", iLen); return 0; } set_string(2, g_szName[id], iLen); return 1; }
public Native_GetAuth(p, n) { new id = get_param(1), iLen = get_param(3); if (!IsPlayerOk(id) || !g_bAuthorized[id]) { set_string(2, "", iLen); return 0; } set_string(2, g_szAuth[id], iLen); return 1; }
public Native_ChatAll(p, n) { new szMsg[192]; get_string(1, szMsg, charsmax(szMsg)); if (!szMsg[0]) return 0; client_print_color(0, print_team_default, "%s", szMsg); return 1; }
public Native_ChatPlayer(p, n) { new id = get_param(1); if (!IsPlayerOk(id)) return 0; new szMsg[192]; get_string(2, szMsg, charsmax(szMsg)); if (!szMsg[0]) return 0; client_print_color(id, print_team_default, "%s", szMsg); return 1; }
public Native_ChatTeam(p, n) { new id = get_param(1); if (!IsPlayerOk(id)) return 0; new szMsg[192]; get_string(2, szMsg, charsmax(szMsg)); if (!szMsg[0]) return 0; SendTeamChat(id, szMsg); return 1; }
public native_claim_daily(iPlugin, iParams) {
    new id = get_param(1)
    if (!is_user_connected(id)) return 0
    new iNow = get_systime(), iWait = 86400 - (iNow - g_iLastDaily[id])
    if (g_iLastDaily[id] != 0 && iWait > 0) return 0
    g_iLastDaily[id] = iNow
    g_iCases[id]++
    g_iCash[id] += 1500
    if (g_iCash[id] > MAX_CASH) g_iCash[id] = MAX_CASH
    SyncPlayerCashHud(id)
    SavePlayerProgression(id)
    return 1
}
public native_daily_wait(iPlugin, iParams) {
    new id = get_param(1)
    if (!is_user_connected(id) || g_iLastDaily[id] == 0) return 0
    new iWait = 86400 - (get_systime() - g_iLastDaily[id])
    return (iWait > 0) ? iWait : 0
}
public native_get_quest(iPlugin, iParams) {
    new id = get_param(1), iIdx = get_param(2)
    if (!is_user_connected(id)) return 0
    switch (iIdx) {
        case 0: return g_iQuestHs[id]
        case 1: return g_iQuestKnife[id]
        case 2: return g_iQuestKills[id]
    }
    return 0
}
public native_claim_quest(iPlugin, iParams) {
    new id = get_param(1), iIdx = get_param(2)
    if (!is_user_connected(id)) return 0
    switch (iIdx) {
        case 0: { if (g_iQuestHs[id] < 10) return 0; g_iQuestHs[id] -= 10; g_iCash[id] += 1500; AddPlayerXp(id, 100); }
        case 1: { if (g_iQuestKnife[id] < 2) return 0; g_iQuestKnife[id] -= 2; g_iCases[id]++; AddPlayerXp(id, 150); }
        case 2: { if (g_iQuestKills[id] < 25) return 0; g_iQuestKills[id] -= 25; g_iCash[id] += 2500; AddPlayerXp(id, 200); }
        default: return 0
    }
    if (g_iCash[id] > MAX_CASH) g_iCash[id] = MAX_CASH
    SyncPlayerCashHud(id); SavePlayerProgression(id)
    return 1
}
public native_has_cosmetic(iPlugin, iParams) {
    new id = get_param(1), iBit = get_param(2)
    return (is_user_connected(id) && (g_iCosmetics[id] & iBit)) ? 1 : 0
}
public native_buy_cosmetic(iPlugin, iParams) {
    new id = get_param(1), iBit = get_param(2), iPrice = get_param(3)
    if (!is_user_connected(id) || (g_iCosmetics[id] & iBit) || g_iCash[id] < iPrice) return 0
    g_iCash[id] -= iPrice; g_iCosmetics[id] |= iBit
    SyncPlayerCashHud(id); SavePlayerProgression(id)
    return 1
}
public native_top_count(iPlugin, iParams) {
    new iCat = get_param(1)
    return (iCat >= 0 && iCat <= 2) ? g_iTopCount[iCat] : 0
}
public native_top_get(iPlugin, iParams) {
    new iCat = get_param(1), iRank = get_param(2), iLen = get_param(4)
    if (iCat < 0 || iCat > 2 || iRank < 0 || iRank >= g_iTopCount[iCat]) return 0
    set_string(3, g_szTopNames[iCat][iRank], iLen)
    return g_iTopValues[iCat][iRank]
}
stock SavePlayerProgression(id) {
    if (!is_user_connected(id)) return
}

stock AddPlayerXp(id, iAmt) {
    if (!is_user_connected(id) || iAmt == 0) return
}