
#if defined _session_manager_included
    #endinput
#endif
#define _session_manager_included

#include "database_api.inc"

new g_PlayerSessionStart[MAX_PLAYERS + 1];
new g_PlayerLastSession[MAX_PLAYERS + 1];
new g_PlayerSessionProfileID[MAX_PLAYERS + 1];

// ==========================================
// PLAYER CONNECTION
// ==========================================

stock session_on_player_connected(id, const player_name[])
{
    if (id < 1 || id > MAX_PLAYERS)
        return;

    g_PlayerSessionStart[id] = 0;
    g_PlayerLastSession[id] = 0;
    g_PlayerSessionProfileID[id] = 0;
}

// ==========================================
// IDENTITY READY
// ==========================================

public MS_OnPlayerIdentityReady(id, profile_id, identity_type)
{
    if (id < 1 || id > MAX_PLAYERS)
        return;

    if (!player_is_connected(id))
        return;

    if (profile_id <= 0)
        return;

    if (!server_database_is_ready())
        return;

    if (g_PlayerSessionStart[id] > 0)
        return;

    new current_time = get_systime();

    g_PlayerSessionProfileID[id] = profile_id;
    g_PlayerSessionStart[id] = current_time;

    if (!server_database_start_session(profile_id, current_time))
    {
        g_PlayerSessionStart[id] = 0;
        g_PlayerSessionProfileID[id] = 0;

        log_amx(
            "[MUNKAMENET] Nem sikerult elinditani a munkamenetet. Jatekos: %d",
            id
        );

        return;
    }

    server_print(
        "[MUNKAMENET] Munkamenet elinditva. Jatekos: %d | Profil: %d",
        id,
        profile_id
    );
}

// ==========================================
// PLAYER DISCONNECTION
// ==========================================

stock session_on_player_disconnected(id, const player_name[])
{
    if (id < 1 || id > MAX_PLAYERS)
        return;

    if (g_PlayerSessionStart[id] <= 0)
        return;

    new session_end = get_systime();

    new duration = session_end - g_PlayerSessionStart[id];

    if (duration < 0)
        duration = 0;

    new profile_id = g_PlayerSessionProfileID[id];

    if (profile_id > 0)
    {
        if (
            server_database_end_session(
                profile_id,
                g_PlayerSessionStart[id],
                session_end,
                duration
            )
        )
        {
            server_print(
                "[MUNKAMENET] Munkamenet lezarva. Jatekos: %s | Ido: %d masodperc.",
                player_name,
                duration
            );
        }
        else
        {
            log_amx(
                "[MUNKAMENET] Nem sikerult lezarni a munkamenetet. Jatekos: %s",
                player_name
            );
        }
    }

    g_PlayerLastSession[id] = duration;
    g_PlayerSessionStart[id] = 0;
    g_PlayerSessionProfileID[id] = 0;
}

// ==========================================
// SESSION API
// ==========================================

stock session_get_time(id)
{
    if (!player_is_connected(id))
        return 0;

    if (g_PlayerSessionStart[id] <= 0)
        return 0;

    new elapsed = get_systime() - g_PlayerSessionStart[id];

    if (elapsed < 0)
        return 0;

    return elapsed;
}

stock session_get_last_time(id)
{
    if (id < 1 || id > MAX_PLAYERS)
        return 0;

    return g_PlayerLastSession[id];
}
