
#include <amxmodx>
#include <amxmisc>

#include "database_api.inc"

#define PLUGIN_NAME    "Playtime API Test"
#define PLUGIN_VERSION "1.0.0"
#define PLUGIN_AUTHOR  "Server Development"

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

    if (!server_database_is_ready())
    {
        console_print(id, "[PLAYTIME] Az adatbazis meg nem elerheto.");
        return PLUGIN_HANDLED;
    }

    g_RequestID++;

    if (!server_database_get_playtime(profile_id, g_RequestID))
    {
        console_print(id, "[PLAYTIME] A lekerdezes inditasa sikertelen.");
        return PLUGIN_HANDLED;
    }

    console_print(
        id,
        "[PLAYTIME] Jatekido-lekerdezes elinditva. Profil: %d | Keresszam: %d",
        profile_id,
        g_RequestID
    );

    return PLUGIN_HANDLED;
}

// ==========================================
// PLAYTIME CALLBACK
// ==========================================

public MS_OnPlayerPlaytimeLoaded(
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
