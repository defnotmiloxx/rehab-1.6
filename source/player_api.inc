
#if defined _player_api_included
    #endinput
#endif
#define _player_api_included

#include "database_api.inc"

new g_ForwardPlaytimeLoaded = -1;

// ==========================================
// NATIVE REGISTRATION
// ==========================================

public plugin_natives()
{
    register_native("server_core_is_player_connected", "native_is_player_connected");
    register_native("server_core_is_player_authorized", "native_is_player_authorized");
    register_native("server_core_is_player_alive", "native_is_player_alive");

    register_native("server_core_get_player_name", "native_get_player_name");
    register_native("server_core_get_player_auth_id", "native_get_player_auth_id");
    register_native("server_core_get_player_team", "native_get_player_team");

    register_native("server_core_get_player_kills", "native_get_player_kills");
    register_native("server_core_get_player_deaths", "native_get_player_deaths");
    register_native("server_core_get_player_suicides", "native_get_player_suicides");

    register_native("server_core_get_player_session_time", "native_get_player_session_time");
    register_native("server_core_get_player_last_session_time", "native_get_player_last_session_time");

    register_native("server_core_get_player_playtime", "native_get_player_playtime");
}

// ==========================================
// INITIALIZATION
// ==========================================

stock player_api_init()
{
    g_ForwardPlaytimeLoaded = CreateMultiForward(
        "SC_OnPlayerPlaytimeLoaded",
        ET_IGNORE,
        FP_CELL,
        FP_CELL,
        FP_CELL,
        FP_CELL,
        FP_CELL
    );
}

// ==========================================
// SHUTDOWN
// ==========================================

stock player_api_shutdown()
{
    if (g_ForwardPlaytimeLoaded >= 0)
    {
        DestroyForward(g_ForwardPlaytimeLoaded);
        g_ForwardPlaytimeLoaded = -1;
    }
}

// ==========================================
// PLAYER STATE
// ==========================================

public native_is_player_connected(plugin_id, params)
{
    return player_is_connected(get_param(1));
}

public native_is_player_authorized(plugin_id, params)
{
    return player_is_authorized(get_param(1));
}

public native_is_player_alive(plugin_id, params)
{
    return player_is_alive(get_param(1));
}

// ==========================================
// PLAYER INFORMATION
// ==========================================

public native_get_player_name(plugin_id, params)
{
    new id = get_param(1);
    new max_length = get_param(3);
    new player_name[32];

    if (!player_get_name(id, player_name, charsmax(player_name)))
    {
        set_string(2, "", max_length);
        return 0;
    }

    set_string(2, player_name, max_length);
    return 1;
}

public native_get_player_auth_id(plugin_id, params)
{
    new id = get_param(1);
    new max_length = get_param(3);
    new auth_id[35];

    if (!player_get_auth_id(id, auth_id, charsmax(auth_id)))
    {
        set_string(2, "", max_length);
        return 0;
    }

    set_string(2, auth_id, max_length);
    return 1;
}

public native_get_player_team(plugin_id, params)
{
    return player_get_team(get_param(1));
}

// ==========================================
// PLAYER STATISTICS
// ==========================================

public native_get_player_kills(plugin_id, params)
{
    return player_get_kills(get_param(1));
}

public native_get_player_deaths(plugin_id, params)
{
    return player_get_deaths(get_param(1));
}

public native_get_player_suicides(plugin_id, params)
{
    return player_get_suicides(get_param(1));
}

// ==========================================
// SESSION
// ==========================================

public native_get_player_session_time(plugin_id, params)
{
    return session_get_time(get_param(1));
}

public native_get_player_last_session_time(plugin_id, params)
{
    return session_get_last_time(get_param(1));
}

// ==========================================
// PLAYTIME
// ==========================================

public native_get_player_playtime(plugin_id, params)
{
    new profile_id = get_param(1);
    new request_id = get_param(2);

    if (profile_id <= 0 || request_id < 0)
        return 0;

    if (!server_database_is_ready())
        return 0;

    return server_database_get_playtime(
        profile_id,
        request_id
    );
}

// ==========================================
// DATABASE CALLBACK
// ==========================================

public MS_OnPlayerPlaytimeLoaded(
    request_id,
    player_id,
    total_playtime,
    session_count,
    last_session
)
{
    if (g_ForwardPlaytimeLoaded < 0)
        return;

    new result;

    ExecuteForward(
        g_ForwardPlaytimeLoaded,
        result,
        request_id,
        player_id,
        total_playtime,
        session_count,
        last_session
    );
}
