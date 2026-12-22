
#include <amxmodx>
#include <amxmisc>
#include <hamsandwich>

#define PLUGIN_NAME    "Server Core"
#define PLUGIN_VERSION "0.4.1"
#define PLUGIN_AUTHOR  "Server Development"

#include "server_core.inc"
#include "event_manager.inc"
#include "player_manager.inc"
#include "session_manager.inc"
#include "identity_api.inc"
#include "event_listener.inc"
#include "player_api.inc"

public plugin_init()
{
    register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);

    register_concmd(
        "server_info",
        "cmd_server_info",
        ADMIN_RCON,
        " - Szerverinformaciok"
    );

    event_manager_init();
    player_manager_init();

    server_print("[SZERVER] v%s elindult.", PLUGIN_VERSION);
}

public plugin_end()
{
    event_manager_shutdown();
}

public cmd_server_info(id, level, cid)
{
    if (!cmd_access(id, level, cid, 1))
        return PLUGIN_HANDLED;

    console_print(id, "SZERVER v%s", PLUGIN_VERSION);
    console_print(id, "Jatekmode: Klasszikus publikus");
    console_print(id, "Allapot: Mukodik");

    return PLUGIN_HANDLED;
}
