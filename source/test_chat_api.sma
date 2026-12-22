
#include <amxmodx>
#include <server_chat>

#define PLUGIN_NAME "Chat API Test"
#define PLUGIN_VERSION "1.2"
#define PLUGIN_AUTHOR "Server Development"

public plugin_init()
{
    register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);

    register_clcmd("chatapitest", "cmd_chat_api_test");
}

public cmd_chat_api_test(id)
{
    server_chat_send_all("[SZERVER] Globalis uzenet teszt.");

    server_chat_send_player(
        id,
        "[SZERVER] Szemelyes uzenet teszt."
    );

    server_chat_send_team(
        id,
        "[SZERVER] Csapat uzenet teszt."
    );

    return PLUGIN_HANDLED;
}
