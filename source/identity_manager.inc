
#if defined _identity_manager_included
    #endinput
#endif
#define _identity_manager_included

#define IDENTITY_TYPE_NONE       0
#define IDENTITY_TYPE_STEAM      1
#define IDENTITY_TYPE_VALVE      2
#define IDENTITY_TYPE_LAN        3

#define IDENTITY_TYPE_NAME_NONE  "NONE"
#define IDENTITY_TYPE_NAME_STEAM "STEAM"
#define IDENTITY_TYPE_NAME_VALVE "VALVE"
#define IDENTITY_TYPE_NAME_LAN   "LAN"

#define IDENTITY_MAX_LENGTH      160

stock identity_build(
    const auth_id[],
    const player_name[],
    const player_ip[],
    identity[],
    identity_length,
    identity_type[]
)
{
    identity[0] = EOS;
    identity_type[0] = EOS;

    if (
        equal(auth_id, "BOT") ||
        equal(auth_id, "HLTV") ||
        equal(auth_id, "STEAM_ID_PENDING") ||
        equal(auth_id, "VALVE_ID_PENDING") ||
        equal(auth_id, "STEAM_ID_LAN") ||
        equal(auth_id, "VALVE_ID_LAN") ||
        equal(auth_id, "UNKNOWN") ||
        auth_id[0] == EOS
    )
    {
        // Shared or temporary identifiers need fallback handling.
    }
    else if (containi(auth_id, "STEAM_") == 0)
    {
        formatex(
            identity,
            identity_length,
            "STEAM:%s",
            auth_id
        );

        copy(
            identity_type,
            15,
            IDENTITY_TYPE_NAME_STEAM
        );

        return IDENTITY_TYPE_STEAM;
    }
    else if (containi(auth_id, "VALVE_") == 0)
    {
        formatex(
            identity,
            identity_length,
            "VALVE:%s",
            auth_id
        );

        copy(
            identity_type,
            15,
            IDENTITY_TYPE_NAME_VALVE
        );

        return IDENTITY_TYPE_VALVE;
    }

    if (player_ip[0] == EOS || player_name[0] == EOS)
        return IDENTITY_TYPE_NONE;

    formatex(
        identity,
        identity_length,
        "LAN:%s:%s",
        player_ip,
        player_name
    );

    copy(
        identity_type,
        15,
        IDENTITY_TYPE_NAME_LAN
    );

    return IDENTITY_TYPE_LAN;
}
