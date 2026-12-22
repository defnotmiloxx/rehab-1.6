#include <amxmodx>
#include <server_core>

#define PLUGIN_NAME "Core API Test"
#define PLUGIN_VERSION "1.0"
#define PLUGIN_AUTHOR "Server Development"

public plugin_init()
{
    register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);

    register_clcmd("say /coretest", "cmd_core_test");
}

public cmd_core_test(id)
{
    if (!server_core_is_player_connected(id))
    {
        client_print(id, print_chat, "[SZERVER] Nem talalhato a jatekos.");
        return PLUGIN_HANDLED;
    }

    new player_name[32];

    server_core_get_player_name(
        id,
        player_name,
        charsmax(player_name)
    );

    client_print(id, print_chat,
        "[SZERVER] Core API mukodik! Udvozollek, %s!",
        player_name
    );

    return PLUGIN_HANDLED;
}