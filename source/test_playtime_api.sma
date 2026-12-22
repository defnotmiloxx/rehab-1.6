
#include <amxmodx>
#include <amxmisc>

#include "server_core.inc"

#define PLUGIN_NAME    "REHAB Playtime API Test"
#define PLUGIN_VERSION "1.1.0"
#define PLUGIN_AUTHOR  "REHAB Development"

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
        "<profile_id> - Jatekido lekerdezese"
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

    new profile_id = str_to_num(argument);

    if (profile_id <= 0)
    {
        console_print(id, "[PLAYTIME] Ervenytelen profilazonosito.");
        return PLUGIN_HANDLED;
    }

    g_RequestID++;

    if (!server_core_get_player_playtime(profile_id, g_RequestID))
    {
        console_print(id, "[PLAYTIME] A lekerdezes inditasa sikertelen.");
        return PLUGIN_HANDLED;
    }

    console_print(
        id,
        "[PLAYTIME] Core API lekerdezes elinditva. Profil: %d | Keresszam: %d",
        profile_id,
        g_RequestID
    );

    return PLUGIN_HANDLED;
}

// ==========================================
// PLAYTIME CALLBACK
// ==========================================

public SC_OnPlayerPlaytimeLoaded(
    request_id,
    player_id,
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
    server_print("[PLAYTIME] Profil: %d", player_id);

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
