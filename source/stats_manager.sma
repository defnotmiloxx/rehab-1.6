#include <amxmodx>

#include "server_core.inc"
#include "identity_api.inc"
#include "database_api.inc"

#define PLUGIN_NAME    "Stats Manager"
#define PLUGIN_VERSION "1.0.0"
#define PLUGIN_AUTHOR  "REHAB Development"

public plugin_init()
{
    register_plugin(
        PLUGIN_NAME,
        PLUGIN_VERSION,
        PLUGIN_AUTHOR
    );

    server_print("[STATS] Stats Manager elindult.");
}

// ==========================================
// PLAYER DEATH EVENT
// ==========================================

public SC_OnPlayerDied(victim, attacker)
{
    if (!server_core_is_player_connected(victim))
        return;

    if (!server_identity_is_ready(victim))
        return;

    new victim_profile_id = server_identity_get_profile_id(victim);

    if (victim_profile_id <= 0)
        return;

    // Every death increments deaths.
    // A suicide also increments suicides.
    if (attacker == victim)
    {
        server_database_add_player_stats(
            victim_profile_id,
            0,
            1,
            1
        );

        return;
    }

    server_database_add_player_stats(
        victim_profile_id,
        0,
        1,
        0
    );

    // World deaths have no valid player attacker.
    if (attacker <= 0)
        return;

    if (!server_core_is_player_connected(attacker))
        return;

    if (!server_identity_is_ready(attacker))
        return;

    new attacker_profile_id = server_identity_get_profile_id(attacker);

    if (attacker_profile_id <= 0)
        return;

    server_database_add_player_stats(
        attacker_profile_id,
        1,
        0,
        0
    );
}
