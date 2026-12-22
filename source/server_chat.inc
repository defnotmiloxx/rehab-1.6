
#if defined _server_chat_included
    #endinput
#endif
#define _server_chat_included

native server_chat_send_all(const message[]);
native server_chat_send_player(id, const message[]);
native server_chat_send_team(id, const message[]);
