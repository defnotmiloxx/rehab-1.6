#include <amxmodx>
#include <amxmisc>
#include <fakemeta>
#include <cstrike>

#define PLUGIN_NAME    "REHAB Spectator Bot Manager"
#define PLUGIN_VERSION "1.0.1"
#define PLUGIN_AUTHOR  "REHAB Development"

#define MAX_SPEC_BOTS 3
#define MAX_ADS       8
#define TASK_MAINTAIN 81001
#define TASK_ADS      81002

new g_iBotUserIds[MAX_SPEC_BOTS];
new g_iBotCount;

new g_pBotCount;
new g_pBotEnabled;
new g_pBotNames[MAX_SPEC_BOTS];

new g_pAdsEnabled;
new g_pAdInterval;
new g_pAds[MAX_ADS];

new g_iAdCount;
new g_iLastAd = -1;

public plugin_init()
{
    register_plugin(
        PLUGIN_NAME,
        PLUGIN_VERSION,
        PLUGIN_AUTHOR
    );

    // ==========================================
    // BOT CONFIGURATION
    // ==========================================

    g_pBotEnabled = register_cvar(
        "rehab_specbot_enabled",
        "1"
    );

    g_pBotCount = register_cvar(
        "rehab_specbot_count",
        "3"
    );

    g_pBotNames[0] = register_cvar(
        "rehab_specbot_name1",
        ".:[REHAB - DD2]\\:."
    );

    g_pBotNames[1] = register_cvar(
        "rehab_specbot_name2",
        "discord.gg/APhAMUhbPB"
    );

    g_pBotNames[2] = register_cvar(
        "rehab_specbot_name3",
        "Made by miloxx, with <3!"
    );

    // ==========================================
    // ADVERTISEMENT CONFIGURATION
    // ==========================================

    g_pAdsEnabled = register_cvar(
        "rehab_specbot_ads",
        "1"
    );

    g_pAdInterval = register_cvar(
        "rehab_specbot_ad_interval",
        "90"
    );

    g_pAds[0] = register_cvar(
        "rehab_specbot_ad1",
        "Csatlakozz: discord.gg/APhAMUhbPB"
    );

    g_pAds[1] = register_cvar(
        "rehab_specbot_ad2",
        "Discord: discord.gg/APhAMUhbPB"
    );

    g_pAds[2] = register_cvar(
        "rehab_specbot_ad3",
        ".:[REHAB - DD2]\\:."
    );

    g_pAds[3] = register_cvar(
        "rehab_specbot_ad4",
        "Made by miloxx, with <3!"
    );

    g_pAds[4] = register_cvar(
        "rehab_specbot_ad5",
        "Csatlakozz a REHAB Discordhoz: discord.gg/APhAMUhbPB"
    );

    // ==========================================
    // ADMIN COMMANDS
    // ==========================================

    register_concmd(
        "rehab_specbot_reload",
        "Command_Reload",
        ADMIN_RCON,
        "- Spectator botok ujratoltese"
    );

    register_concmd(
        "rehab_specbot_status",
        "Command_Status",
        ADMIN_RCON,
        "- Spectator bot statusz"
    );

    register_concmd(
        "rehab_specbot_ad",
        "Command_Advertisement",
        ADMIN_RCON,
        "- Azonnali hirdetes"
    );

    // ==========================================
    // TASKS
    // ==========================================

    set_task(
        5.0,
        "Task_MaintainBots",
        TASK_MAINTAIN,
        "",
        0,
        "b"
    );

    new Float:adInterval = get_pcvar_float(g_pAdInterval);

    if (adInterval < 10.0)
    {
        adInterval = 10.0;
    }

    set_task(
        adInterval,
        "Task_Advertisement",
        TASK_ADS,
        "",
        0,
        "b"
    );

    server_print(
        "[REHAB] Spectator Bot Manager v%s betoltve.",
        PLUGIN_VERSION
    );
}

// ==========================================
// BOT MAINTENANCE
// ==========================================

public Task_MaintainBots()
{
    if (!get_pcvar_num(g_pBotEnabled))
    {
        return;
    }

    new desired = get_pcvar_num(g_pBotCount);

    if (desired < 0)
    {
        desired = 0;
    }

    if (desired > MAX_SPEC_BOTS)
    {
        desired = MAX_SPEC_BOTS;
    }

    g_iBotCount = desired;

    for (new i = 0; i < desired; i++)
    {
        new bot = FindBotByUserId(g_iBotUserIds[i]);

        if (bot > 0)
        {
            continue;
        }

        g_iBotUserIds[i] = 0;

        CreateSpectatorBot(i);
    }

    for (new i = desired; i < MAX_SPEC_BOTS; i++)
    {
        if (g_iBotUserIds[i] > 0)
        {
            RemoveSpectatorBot(i);
        }
    }
}

// ==========================================
// CREATE SPECTATOR BOT
// ==========================================

CreateSpectatorBot(slot)
{
    if (slot < 0 || slot >= MAX_SPEC_BOTS)
    {
        return 0;
    }

    new name[32];

    get_pcvar_string(
        g_pBotNames[slot],
        name,
        charsmax(name)
    );

    if (!name[0])
    {
        formatex(
            name,
            charsmax(name),
            "[REHAB] Spectator %d",
            slot + 1
        );
    }

    // Create fake client.

    new bot = engfunc(
        EngFunc_CreateFakeClient,
        name
    );

    if (!bot || !pev_valid(bot))
    {
        log_amx(
            "[SPECTATOR] Nem sikerult letrehozni a botot: %s",
            name
        );

        return 0;
    }

    new rejectReason[128];

    rejectReason[0] = EOS;

    // Initialize player entity.

    dllfunc(
        MetaFunc_CallGameEntity,
        "player",
        bot
    );

    // Mark as fake client.

    set_pev(
        bot,
        pev_flags,
        pev(bot, pev_flags) | FL_FAKECLIENT
    );

    set_user_info(bot, "*bot", "1");
    set_user_info(bot, "rate", "3500");
    set_user_info(bot, "cl_updaterate", "25");
    set_user_info(bot, "cl_lw", "1");
    set_user_info(bot, "cl_lc", "1");

    // Connect fake client.

    dllfunc(
        DLLFunc_ClientConnect,
        bot,
        name,
        "127.0.0.1",
        rejectReason
    );

    // Enter game.

    dllfunc(
        DLLFunc_ClientPutInServer,
        bot
    );

    if (!is_user_connected(bot))
    {
        log_amx(
            "[SPECTATOR] Bot csatlakozasi hiba: %s",
            name
        );

        return 0;
    }

    g_iBotUserIds[slot] = get_user_userid(bot);

    // Set spectator after initialization.

    set_task(
        0.5,
        "Task_SetSpectator",
        bot
    );

    log_amx(
        "[SPECTATOR] Bot letrehozva: %s | ID: %d",
        name,
        bot
    );

    return bot;
}

// ==========================================
// SET SPECTATOR TEAM
// ==========================================

public Task_SetSpectator(bot)
{
    if (!is_user_connected(bot) || !is_user_bot(bot))
    {
        return;
    }

    cs_set_user_team(
        bot,
        CS_TEAM_SPECTATOR
    );

    log_amx(
        "[SPECTATOR] Spectator csapat beallitva. ID: %d",
        bot
    );
}

// ==========================================
// FIND BOT
// ==========================================

FindBotByUserId(userid)
{
    if (userid <= 0)
    {
        return 0;
    }

    for (new id = 1; id <= get_maxplayers(); id++)
    {
        if (!is_user_connected(id))
        {
            continue;
        }

        if (!is_user_bot(id))
        {
            continue;
        }

        if (get_user_userid(id) == userid)
        {
            return id;
        }
    }

    return 0;
}

// ==========================================
// REMOVE BOT
// ==========================================

RemoveSpectatorBot(slot)
{
    if (slot < 0 || slot >= MAX_SPEC_BOTS)
    {
        return;
    }

    new bot = FindBotByUserId(
        g_iBotUserIds[slot]
    );

    if (bot > 0)
    {
        new userid = get_user_userid(bot);

        server_cmd(
            "kick #%d",
            userid
        );

        server_exec();

        log_amx(
            "[SPECTATOR] Bot eltavolitva. ID: %d",
            userid
        );
    }

    g_iBotUserIds[slot] = 0;
}

// ==========================================
// ADVERTISEMENT SYSTEM
// ==========================================

public Task_Advertisement()
{
    if (!get_pcvar_num(g_pAdsEnabled))
    {
        return;
    }

    if (g_iAdCount <= 0)
    {
        g_iAdCount = 5;
    }

    SendRandomAdvertisement();
}

SendRandomAdvertisement()
{
    if (!get_pcvar_num(g_pAdsEnabled))
    {
        return;
    }

    new availableAds[MAX_ADS];
    new count;

    for (new i = 0; i < MAX_ADS; i++)
    {
        new ad[192];

        get_pcvar_string(
            g_pAds[i],
            ad,
            charsmax(ad)
        );

        if (ad[0])
        {
            availableAds[count++] = i;
        }
    }

    if (count <= 0)
    {
        return;
    }

    new selected;

    if (count == 1)
    {
        selected = availableAds[0];
    }
    else
    {
        new position;

        do
        {
            position = random(count);
        }
        while (availableAds[position] == g_iLastAd);

        selected = availableAds[position];
    }

    g_iLastAd = availableAds[selected];

    new message[192];

    get_pcvar_string(
        g_pAds[g_iLastAd],
        message,
        charsmax(message)
    );

    client_print(
        0,
        print_chat,
        "%s",
        message
    );
}

// ==========================================
// ADMIN COMMANDS
// ==========================================

public Command_Reload(id, level, cid)
{
    if (!cmd_access(id, level, cid, 1))
    {
        return PLUGIN_HANDLED;
    }

    for (new i = 0; i < MAX_SPEC_BOTS; i++)
    {
        RemoveSpectatorBot(i);
    }

    set_task(
        1.0,
        "Task_MaintainBots",
        TASK_MAINTAIN
    );

    console_print(
        id,
        "[REHAB] Spectator bot rendszer ujratoltese elindult."
    );

    return PLUGIN_HANDLED;
}

public Command_Status(id, level, cid)
{
    if (!cmd_access(id, level, cid, 1))
    {
        return PLUGIN_HANDLED;
    }

    new found;

    console_print(
        id,
        "========== REHAB SPECTATOR STATUS =========="
    );

    for (new i = 0; i < MAX_SPEC_BOTS; i++)
    {
        new bot = FindBotByUserId(
            g_iBotUserIds[i]
        );

        if (bot > 0)
        {
            new name[32];

            get_user_name(
                bot,
                name,
                charsmax(name)
            );

            console_print(
                id,
                "Slot %d: %s | ID: %d | Spectator: %s",
                i + 1,
                name,
                bot,
                cs_get_user_team(bot) == CS_TEAM_SPECTATOR ? "IGEN" : "NEM"
            );

            found++;
        }
        else
        {
            console_print(
                id,
                "Slot %d: NINCS AKTIV BOT",
                i + 1
            );
        }
    }

    console_print(
        id,
        "Aktiv botok: %d / %d",
        found,
        g_iBotCount
    );

    console_print(
        id,
        "============================================"
    );

    return PLUGIN_HANDLED;
}

public Command_Advertisement(id, level, cid)
{
    if (!cmd_access(id, level, cid, 1))
    {
        return PLUGIN_HANDLED;
    }

    SendRandomAdvertisement();

    console_print(
        id,
        "[REHAB] Hirdetes elkuldve."
    );

    return PLUGIN_HANDLED;
}

// ==========================================
// PLUGIN SHUTDOWN
// ==========================================

public plugin_end()
{
    remove_task(TASK_MAINTAIN);
    remove_task(TASK_ADS);

    for (new i = 0; i < MAX_SPEC_BOTS; i++)
    {
        RemoveSpectatorBot(i);
    }

    server_print(
        "[REHAB] Spectator Bot Manager leallitva."
    );
}
