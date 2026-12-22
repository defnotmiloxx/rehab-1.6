
#if defined _player_api_included
    #endinput
#endif
#define _player_api_included

#include "database_api.inc"
#include "identity_api.inc"

#define MAX_PENDING_PLAYTIME_REQUESTS 64

// ==========================================
// PLAYTIME REQUEST STORAGE
// ==========================================

new g_PlaytimeForward[MAX_PENDING_PLAYTIME_REQUESTS];
new g_PlaytimeRequestID[MAX_PENDING_PLAYTIME_REQUESTS];
new g_PlaytimeExternalRequestID[MAX_PENDING_PLAYTIME_REQUESTS];

new g_NextPlaytimeRequestID = 1;

// ==========================================
// NATIVES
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
    for (new i = 0; i < MAX_PENDING_PLAYTIME_REQUESTS; i++)
    {
        g_PlaytimeForward[i] = -1;
        g_PlaytimeRequestID[i] = 0;
        g_PlaytimeExternalRequestID[i] = 0;
    }

    g_NextPlaytimeRequestID = 1;

    server_print("[CORE] Player API inicializalva.");
}

// ==========================================
// SHUTDOWN
// ==========================================

stock player_api_shutdown()
{
    for (new i = 0; i < MAX_PENDING_PLAYTIME_REQUESTS; i++)
    {
        if (g_PlaytimeForward[i] >= 0)
        {
            DestroyForward(g_PlaytimeForward[i]);
        }

        g_PlaytimeForward[i] = -1;
        g_PlaytimeRequestID[i] = 0;
        g_PlaytimeExternalRequestID[i] = 0;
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
// PLAYTIME REQUEST
// ==========================================

public native_get_player_playtime(plugin_id, params)
{
    if (params < 2)
        return 0;

    new id = get_param(1);
    new external_request_id = get_param(2);

    if (!player_is_connected(id))
        return 0;

    if (!player_is_authorized(id))
        return 0;

    if (!server_identity_is_ready(id))
        return 0;

    if (!server_database_is_ready())
        return 0;

    new profile_id = server_identity_get_profile_id(id);

    if (profile_id <= 0)
        return 0;

    // Find a free request slot.

    new slot = -1;

    for (new i = 0; i < MAX_PENDING_PLAYTIME_REQUESTS; i++)
    {
        if (g_PlaytimeForward[i] < 0)
        {
            slot = i;
            break;
        }
    }

    if (slot < 0)
    {
        log_amx("[CORE] Nincs szabad Playtime keres slot.");
        return 0;
    }

    // Generate an internal request ID.

    new internal_request_id = g_NextPlaytimeRequestID++;

    if (g_NextPlaytimeRequestID <= 0)
        g_NextPlaytimeRequestID = 1;

    // Create callback for the requesting plugin.

    new forward_handle = CreateOneForward(
        plugin_id,
        "SC_OnPlayerPlaytimeLoaded",
        FP_CELL,
        FP_CELL,
        FP_CELL,
        FP_CELL,
        FP_CELL
    );

    if (forward_handle < 0)
    {
        log_amx("[CORE] Playtime callback letrehozasa sikertelen.");
        return 0;
    }

    // Store request information.

    g_PlaytimeForward[slot] = forward_handle;
    g_PlaytimeRequestID[slot] = internal_request_id;
    g_PlaytimeExternalRequestID[slot] = external_request_id;

    // Start database request.

    new result = server_database_get_playtime(
        profile_id,
        internal_request_id
    );

    if (!result)
    {
        DestroyForward(g_PlaytimeForward[slot]);

        g_PlaytimeForward[slot] = -1;
        g_PlaytimeRequestID[slot] = 0;
        g_PlaytimeExternalRequestID[slot] = 0;

        return 0;
    }

    return 1;
}

// ==========================================
// PLAYTIME DATABASE CALLBACK
// ==========================================

public MS_OnPlayerPlaytimeLoaded(
    internal_request_id,
    player_id,
    total_playtime,
    session_count,
    last_session
)
{
    for (new i = 0; i < MAX_PENDING_PLAYTIME_REQUESTS; i++)
    {
        if (g_PlaytimeRequestID[i] != internal_request_id)
            continue;

        if (g_PlaytimeForward[i] < 0)
            return;

        new forward_handle = g_PlaytimeForward[i];
        new external_request_id = g_PlaytimeExternalRequestID[i];

        // Execute callback in the requesting plugin.

        new callback_result;

        ExecuteForward(
            forward_handle,
            callback_result,
            external_request_id,
            player_id,
            total_playtime,
            session_count,
            last_session
        );

        // Release request slot.

        DestroyForward(forward_handle);

        g_PlaytimeForward[i] = -1;
        g_PlaytimeRequestID[i] = 0;
        g_PlaytimeExternalRequestID[i] = 0;

        return;
    }
}
