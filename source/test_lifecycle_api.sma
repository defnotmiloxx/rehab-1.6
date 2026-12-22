
#include <amxmodx>
#include <server_core>

#define PLUGIN_NAME "Lifecycle API Test"
#define PLUGIN_VERSION "1.2"
#define PLUGIN_AUTHOR "Server Development"

stock format_duration(seconds, output[], len)
{
    new hours = seconds / 3600;
    new minutes = (seconds % 3600) / 60;
    new remaining_seconds = seconds % 60;

    formatex(
        output,
        len,
        "%d ora %d perc %d mp",
        hours,
        minutes,
        remaining_seconds
    );
}

public plugin_init()
{
    register_plugin(
        PLUGIN_NAME,
        PLUGIN_VERSION,
        PLUGIN_AUTHOR
    );

    register_clcmd(
        "lifecycle_test",
        "cmd_lifecycle_test"
    );
}

public cmd_lifecycle_test(id)
{
    if (!server_core_is_player_connected(id))
        return PLUGIN_HANDLED;

    new player_name[32];
    new auth_id[35];

    server_core_get_player_name(id, player_name, charsmax(player_name));
    server_core_get_player_auth_id(id, auth_id, charsmax(auth_id));

    new is_authorized = server_core_is_player_authorized(id);
    new is_alive = server_core_is_player_alive(id);

    new team = server_core_get_player_team(id);

    new kills = server_core_get_player_kills(id);
    new deaths = server_core_get_player_deaths(id);
    new suicides = server_core_get_player_suicides(id);

    new session_time = server_core_get_player_session_time(id);
    new last_session = server_core_get_player_last_session_time(id);

    new session_text[64];
    new last_session_text[64];

    format_duration(session_time, session_text, charsmax(session_text));
    format_duration(last_session, last_session_text, charsmax(last_session_text));

    console_print(id, "========== JATEKOS ADATOK ==========");
    console_print(id, "Nev: %s", player_name);
    console_print(id, "SteamID: %s", auth_id);
    console_print(id, "Hitelesitve: %s", is_authorized ? "Igen" : "Nem");
    console_print(id, "Eletben: %s", is_alive ? "Igen" : "Nem");
    console_print(id, "Csapat: %d", team);

    console_print(id, "========== STATISZTIKAK ============");
    console_print(id, "Olesek: %d", kills);
    console_print(id, "Halalok: %d", deaths);
    console_print(id, "Ongyilkossagok: %d", suicides);

    console_print(id, "============ JATEKIDO ==============");
    console_print(id, "Aktualis munkamenet: %s", session_text);
    console_print(id, "Utolso munkamenet: %s", last_session_text);

    console_print(id, "====================================");

    return PLUGIN_HANDLED;
}
