
#if defined _identity_api_included
    #endinput
#endif
#define _identity_api_included

#define SERVER_IDENTITY_NONE   0
#define SERVER_IDENTITY_STEAM  1
#define SERVER_IDENTITY_VALVE  2
#define SERVER_IDENTITY_LAN    3

native server_identity_is_ready(id);
native server_identity_get_profile_id(id);
native server_identity_get_type(id);
native server_identity_get_value(id, identity[], len);
