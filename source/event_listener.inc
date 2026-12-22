
#if defined _event_listener_included
    #endinput
#endif
#define _event_listener_included

public SC_OnPlayerConnected(id, player_name[])
{
    server_print(
        "[JATEKOS] %s csatlakozott. (ID: %d)",
        player_name,
        id
    );

    session_on_player_connected(
        id,
        player_name
    );
}

public SC_OnPlayerAuthorized(id, auth_id[])
{
    server_print(
        "[JATEKOS] %d hitelesitve. SteamID: %s",
        id,
        auth_id
    );
}

public SC_OnPlayerSpawned(id)
{
    server_print(
        "[JATEKOS] %d ujraeledt.",
        id
    );
}

public SC_OnPlayerDied(id, attacker)
{
    server_print(
        "[JATEKOS] %d meghalt. Tamado: %d",
        id,
        attacker
    );
}

public SC_OnPlayerTeamChanged(id, old_team, new_team)
{
    server_print(
        "[JATEKOS] %d csapatot valtott. %d -> %d",
        id,
        old_team,
        new_team
    );
}

public SC_OnPlayerDisconnected(id, player_name[])
{
    server_print(
        "[JATEKOS] %s kilepett a szerverrol. (ID: %d)",
        player_name,
        id
    );

    session_on_player_disconnected(
        id,
        player_name
    );
}
