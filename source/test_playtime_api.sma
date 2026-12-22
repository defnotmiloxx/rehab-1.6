
#include <amxmodx>
#include <amxmisc>

#include "server_core.inc"

#define PLUGIN_NAME "REHAB Playtime API Test"
#define PLUGIN_VERSION "2.0.0"
#define PLUGIN_AUTHOR "REHAB Development"

// ==========================================
// REQUEST TRACKING
// ==========================================

new g_RequestID = 0;

// ==========================================
// INITIALIZATION
// ==========================================

public plugin_init()
{
    register_plugin(
        PLUGIN_NAME,
        PLUGIN_VERSION,
        PLUGIN_AUTHOR
    );

    register_concmd(
        "server_playtime",
        "cmd_server_playtime",
        ADMIN_RCON,
        "<player_id> - Jatekido lekerdezese"
    );
}

// ==========================================
// PLAYTIME COMMAND
// ==========================================

public cmd_server_playtime(id, level, cid)
{
    if (!cmd_access(id, level, cid, 2))
        return PLUGIN_HANDLED;

    new argument[16];
    read_argv(1, argument, charsmax(argument));

    new player_id = str_to_num(argument);

    if (player_id < 1 || player_id > 32)
    {
        console_print(id, "[PLAYTIME] Ervenytelen jatekosazonosito.");
        return PLUGIN_HANDLED;
    }

    if (!server_core_is_player_connected(player_id))
    {
        console_print(id, "[PLAYTIME] A jatekos nem csatlakozik.");
        return PLUGIN_HANDLED;
    }

    if (!server_core_is_player_authorized(player_id))
    {
        console_print(id, "[PLAYTIME] A jatekos meg nincs hitelesitve.");
        return PLUGIN_HANDLED;
    }

    g_RequestID++;

    if (g_RequestID <= 0)
        g_RequestID = 1;

    if (!server_core_get_player_playtime(player_id, g_RequestID))
    {
        console_print(id, "[PLAYTIME] A lekerdezes inditasa sikertelen.");
        return PLUGIN_HANDLED;
    }

    console_print(
        id,
        "[PLAYTIME] Core API lekerdezes elinditva. Jatekos: %d | Keresszam: %d",
        player_id,
        g_RequestID
    );

    return PLUGIN_HANDLED;
}

// ==========================================
// PLAYTIME CALLBACK
// ==========================================

public SC_OnPlayerPlaytimeLoaded(
    request_id,
    profile_id,
    total_playtime,
    session_count,
    last_session
)
{
    new total_hours = total_playtime / 3600;
    new total_minutes = (total_playtime % 3600) / 60;
    new total_seconds = total_playtime % 60;

    new last_minutes = last_session / 60;
    new last_seconds = last_session % 60;

    server_print("[PLAYTIME] ================================");
    server_print("[PLAYTIME] Profil: %d", profile_id);

    server_print(
        "[PLAYTIME] Osszes jatekido: %d ora %d perc %d masodperc",
        total_hours,
        total_minutes,
        total_seconds
    );

    server_print(
        "[PLAYTIME] Munkamenetek szama: %d",
        session_count
    );

    server_print(
        "[PLAYTIME] Utolso munkamenet: %d perc %d masodperc",
        last_minutes,
        last_seconds
    );

    server_print("[PLAYTIME] Keresszam: %d", request_id);
    server_print("[PLAYTIME] ================================");
}
