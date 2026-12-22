
#if defined _player_manager_included
    #endinput
#endif
#define _player_manager_included

#define MAX_PLAYERS 32

new g_PlayerName[MAX_PLAYERS + 1][32];
new g_PlayerAuthID[MAX_PLAYERS + 1][35];

new bool:g_PlayerConnected[MAX_PLAYERS + 1];
new bool:g_PlayerAuthorized[MAX_PLAYERS + 1];
new bool:g_PlayerAlive[MAX_PLAYERS + 1];
new bool:g_PlayerAuthorizationEventSent[MAX_PLAYERS + 1];

new g_PlayerTeam[MAX_PLAYERS + 1];

new g_PlayerKills[MAX_PLAYERS + 1];
new g_PlayerDeaths[MAX_PLAYERS + 1];
new g_PlayerSuicides[MAX_PLAYERS + 1];

// ==========================================
// INITIALIZATION
// ==========================================

stock player_manager_init()
{
    RegisterHam(
        Ham_Spawn,
        "player",
        "fw_player_spawn_post",
        1
    );

    RegisterHam(
        Ham_Killed,
        "player",
        "fw_player_killed_post",
        1
    );

    register_event("TeamInfo", "event_player_team", "a");

    server_print("[JATEKOS] Player Manager elindult.");
}

// ==========================================
// PLAYER INITIALIZATION
// ==========================================

public client_connect(id)
{
    if (id < 1 || id > MAX_PLAYERS)
        return;

    g_PlayerConnected[id] = false;
    g_PlayerAuthorized[id] = false;
    g_PlayerAlive[id] = false;
    g_PlayerAuthorizationEventSent[id] = false;

    g_PlayerName[id][0] = EOS;
    g_PlayerAuthID[id][0] = EOS;

    g_PlayerTeam[id] = SERVER_TEAM_UNASSIGNED;

    g_PlayerKills[id] = 0;
    g_PlayerDeaths[id] = 0;
    g_PlayerSuicides[id] = 0;
}

// ==========================================
// PLAYER CONNECTION
// ==========================================

public client_putinserver(id)
{
    if (id < 1 || id > MAX_PLAYERS)
        return;

    g_PlayerConnected[id] = true;

    get_user_name(
        id,
        g_PlayerName[id],
        charsmax(g_PlayerName[])
    );

    event_emit_player_connected(
        id,
        g_PlayerName[id]
    );

    // Authorization may have happened earlier.
    player_emit_authorization(id);
}

// ==========================================
// PLAYER AUTHORIZATION
// ==========================================

public client_authorized(id, const auth_id[])
{
    if (id < 1 || id > MAX_PLAYERS)
        return;

    copy(
        g_PlayerAuthID[id],
        charsmax(g_PlayerAuthID[]),
        auth_id
    );

    g_PlayerAuthorized[id] = true;

    // If already connected, emit immediately.
    // Otherwise client_putinserver will emit it.
    player_emit_authorization(id);
}

stock player_emit_authorization(id)
{
    if (!player_is_connected(id))
        return;

    if (!player_is_authorized(id))
        return;

    if (g_PlayerAuthorizationEventSent[id])
        return;

    g_PlayerAuthorizationEventSent[id] = true;

    event_emit_player_authorized(
        id,
        g_PlayerAuthID[id]
    );
}

// ==========================================
// PLAYER SPAWN
// ==========================================

public fw_player_spawn_post(id)
{
    if (!player_is_connected(id))
        return HAM_IGNORED;

    if (!is_user_alive(id))
        return HAM_IGNORED;

    if (g_PlayerAlive[id])
        return HAM_IGNORED;

    g_PlayerAlive[id] = true;

    event_emit_player_spawned(id);

    return HAM_IGNORED;
}

// ==========================================
// PLAYER DEATH
// ==========================================

public fw_player_killed_post(victim, attacker, should_gib)
{
    if (!player_is_connected(victim))
        return HAM_IGNORED;

    if (!g_PlayerAlive[victim])
        return HAM_IGNORED;

    g_PlayerAlive[victim] = false;
    g_PlayerDeaths[victim]++;

    if (attacker == victim)
    {
        g_PlayerSuicides[victim]++;
    }
    else if (player_is_connected(attacker))
    {
        g_PlayerKills[attacker]++;
    }

    event_emit_player_died(
        victim,
        attacker
    );

    return HAM_IGNORED;
}

// ==========================================
// PLAYER TEAM CHANGE
// ==========================================

public event_player_team()
{
    new id = read_data(1);

    if (!player_is_connected(id))
        return;

    new team_name[16];

    read_data(
        2,
        team_name,
        charsmax(team_name)
    );

    new new_team = SERVER_TEAM_UNASSIGNED;

    if (equal(team_name, "TERRORIST"))
        new_team = SERVER_TEAM_TERRORIST;
    else if (equal(team_name, "CT"))
        new_team = SERVER_TEAM_CT;
    else if (equal(team_name, "SPECTATOR"))
        new_team = SERVER_TEAM_SPECTATOR;

    new old_team = g_PlayerTeam[id];

    if (old_team == new_team)
        return;

    g_PlayerTeam[id] = new_team;

    event_emit_player_team_changed(
        id,
        old_team,
        new_team
    );
}

// ==========================================
// PLAYER DISCONNECTION
// ==========================================

public client_disconnected(id)
{
    if (!player_is_connected(id))
        return;

    new player_name[32];

    copy(
        player_name,
        charsmax(player_name),
        g_PlayerName[id]
    );

    event_emit_player_disconnected(
        id,
        player_name
    );

    g_PlayerConnected[id] = false;
    g_PlayerAuthorized[id] = false;
    g_PlayerAlive[id] = false;
    g_PlayerAuthorizationEventSent[id] = false;

    g_PlayerName[id][0] = EOS;
    g_PlayerAuthID[id][0] = EOS;

    g_PlayerTeam[id] = SERVER_TEAM_UNASSIGNED;

    g_PlayerKills[id] = 0;
    g_PlayerDeaths[id] = 0;
    g_PlayerSuicides[id] = 0;
}

// ==========================================
// PLAYER STATE API
// ==========================================

stock bool:player_is_connected(id)
{
    if (id < 1 || id > MAX_PLAYERS)
        return false;

    return g_PlayerConnected[id];
}

stock bool:player_is_authorized(id)
{
    if (!player_is_connected(id))
        return false;

    return g_PlayerAuthorized[id];
}

stock bool:player_is_alive(id)
{
    if (!player_is_connected(id))
        return false;

    return g_PlayerAlive[id];
}

// ==========================================
// PLAYER INFORMATION API
// ==========================================

stock player_get_name(id, name[], len)
{
    if (!player_is_connected(id))
    {
        name[0] = EOS;
        return 0;
    }

    copy(name, len, g_PlayerName[id]);

    return 1;
}

stock player_get_auth_id(id, auth_id[], len)
{
    if (!player_is_authorized(id))
    {
        auth_id[0] = EOS;
        return 0;
    }

    copy(auth_id, len, g_PlayerAuthID[id]);

    return 1;
}

stock player_get_team(id)
{
    if (!player_is_connected(id))
        return SERVER_TEAM_UNASSIGNED;

    return g_PlayerTeam[id];
}

// ==========================================
// PLAYER STATISTICS API
// ==========================================

stock player_get_kills(id)
{
    if (!player_is_connected(id))
        return 0;

    return g_PlayerKills[id];
}

stock player_get_deaths(id)
{
    if (!player_is_connected(id))
        return 0;

    return g_PlayerDeaths[id];
}

stock player_get_suicides(id)
{
    if (!player_is_connected(id))
        return 0;

    return g_PlayerSuicides[id];
}
