
#if defined _event_manager_included
    #endinput
#endif
#define _event_manager_included

new g_ForwardPlayerConnected = -1;
new g_ForwardPlayerAuthorized = -1;
new g_ForwardPlayerSpawned = -1;
new g_ForwardPlayerDied = -1;
new g_ForwardPlayerTeamChanged = -1;
new g_ForwardPlayerDisconnected = -1;

stock event_manager_init()
{
    g_ForwardPlayerConnected = CreateMultiForward(
        "SC_OnPlayerConnected",
        ET_IGNORE,
        FP_CELL,
        FP_STRING
    );

    g_ForwardPlayerAuthorized = CreateMultiForward(
        "SC_OnPlayerAuthorized",
        ET_IGNORE,
        FP_CELL,
        FP_STRING
    );

    g_ForwardPlayerSpawned = CreateMultiForward(
        "SC_OnPlayerSpawned",
        ET_IGNORE,
        FP_CELL
    );

    g_ForwardPlayerDied = CreateMultiForward(
        "SC_OnPlayerDied",
        ET_IGNORE,
        FP_CELL,
        FP_CELL
    );

    g_ForwardPlayerTeamChanged = CreateMultiForward(
        "SC_OnPlayerTeamChanged",
        ET_IGNORE,
        FP_CELL,
        FP_CELL,
        FP_CELL
    );

    g_ForwardPlayerDisconnected = CreateMultiForward(
        "SC_OnPlayerDisconnected",
        ET_IGNORE,
        FP_CELL,
        FP_STRING
    );

    server_print("[ESEMENY] Event Manager elindult.");
}

stock event_emit_player_connected(id, const player_name[])
{
    new result;

    if (g_ForwardPlayerConnected >= 0)
        ExecuteForward(g_ForwardPlayerConnected, result, id, player_name);
}

stock event_emit_player_authorized(id, const auth_id[])
{
    new result;

    if (g_ForwardPlayerAuthorized >= 0)
        ExecuteForward(g_ForwardPlayerAuthorized, result, id, auth_id);
}

stock event_emit_player_spawned(id)
{
    new result;

    if (g_ForwardPlayerSpawned >= 0)
        ExecuteForward(g_ForwardPlayerSpawned, result, id);
}

stock event_emit_player_died(id, attacker)
{
    new result;

    if (g_ForwardPlayerDied >= 0)
        ExecuteForward(g_ForwardPlayerDied, result, id, attacker);
}

stock event_emit_player_team_changed(id, old_team, new_team)
{
    new result;

    if (g_ForwardPlayerTeamChanged >= 0)
    {
        ExecuteForward(
            g_ForwardPlayerTeamChanged,
            result,
            id,
            old_team,
            new_team
        );
    }
}

stock event_emit_player_disconnected(id, const player_name[])
{
    new result;

    if (g_ForwardPlayerDisconnected >= 0)
        ExecuteForward(g_ForwardPlayerDisconnected, result, id, player_name);
}

stock event_manager_shutdown()
{
    if (g_ForwardPlayerConnected >= 0)
        DestroyForward(g_ForwardPlayerConnected);

    if (g_ForwardPlayerAuthorized >= 0)
        DestroyForward(g_ForwardPlayerAuthorized);

    if (g_ForwardPlayerSpawned >= 0)
        DestroyForward(g_ForwardPlayerSpawned);

    if (g_ForwardPlayerDied >= 0)
        DestroyForward(g_ForwardPlayerDied);

    if (g_ForwardPlayerTeamChanged >= 0)
        DestroyForward(g_ForwardPlayerTeamChanged);

    if (g_ForwardPlayerDisconnected >= 0)
        DestroyForward(g_ForwardPlayerDisconnected);

    g_ForwardPlayerConnected = -1;
    g_ForwardPlayerAuthorized = -1;
    g_ForwardPlayerSpawned = -1;
    g_ForwardPlayerDied = -1;
    g_ForwardPlayerTeamChanged = -1;
    g_ForwardPlayerDisconnected = -1;

    server_print("[ESEMENY] Event Manager leallt.");
}
