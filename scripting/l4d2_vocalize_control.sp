#pragma semicolon 1
#pragma newdecls required

//#define DEBUG

#define PLUGIN_VERSION "1.0"

#include <sourcemod>
#include <sdktools>
#include <sceneprocessor>
//#include <sdkhooks>

ArrayList gaggedPlayers[MAXPLAYERS];

// #define WINDOW_SIZE 16
// int WINDOW_MAX_REQUESTS = 6;
// float WINDOW_TIME_S = 10.0;
// enum struct VocalizeData {
// 	float timestamps[WINDOW_SIZE];
// 	int count;
// 	int cursor;

// 	bool Advance() {
// 		float now = GetGameTime();

// 		PrintToServer("cnt=%d cur=%d now=%f", this.count, this.cursor, now);

// 		if(this.count < WINDOW_MAX_REQUESTS) {
// 			this.timestamps[this.cursor] = now;
// 			this.cursor = (this.cursor + 1) % WINDOW_MAX_REQUESTS;
// 			this.count++;
// 			return true;
// 		}

// 		if(now - this.timestamps[this.cursor] >= WINDOW_TIME_S) {
// 			this.timestamps[this.cursor] = now;
// 			this.cursor = (this.cursor + 1) % WINDOW_MAX_REQUESTS;
// 			return true;
// 		}
// 		return false;
// 	}

// 	float NextAllowed() {
// 		if (this.count < WINDOW_SIZE) return 0.0;
//     	return WINDOW_TIME_S - (GetGameTime() - this.timestamps[this.cursor]);
// 	}

// 	void Reset() {
// 		this.count = 0;
// 		this.cursor = 0;
// 	}
// }

// VocalizeData g_vocalizeData[MAXPLAYERS+1];

ConVar cvarMaxCount;
ConVar cvarForgiveRate;

enum struct VocalizeData {
	int index;
	int count;
	Handle forgiveTimer;

	void Init(int i) {
		this.index = i;
		this.forgiveTimer = null;
	}

	bool CanVocalize() {
		// PrintToServer("vocalize count=%d decay=%b", this.count, this.unblockTimer != null);
		if(this.forgiveTimer != null) {
			delete this.forgiveTimer;
		}
		if(this.count > cvarMaxCount.IntValue) {
			this.forgiveTimer = CreateTimer(cvarForgiveRate.FloatValue, Timer_Forgive, this.index, TIMER_REPEAT);
			return false;
		}
		// Only increment count when not blocked
		// Otherwise user could unknowingly give themselves a long reset period
		this.count++;
		return true;
	}


	void Reset() {
		this.count = 0;
		if(this.forgiveTimer != null) {
			delete this.forgiveTimer;
		}
	}
}
VocalizeData g_vocalizeData[MAXPLAYERS+1];
Action Timer_Forgive(Handle h, int client) {
	g_vocalizeData[client].count--;
	if(g_vocalizeData[client].count <= 0) {
		g_vocalizeData[client].forgiveTimer = null;
		return Plugin_Handled;
	}
	return Plugin_Continue;
}

void InitVocalizeData() {
	for(int i = 1; i < MAXPLAYERS + 1; i++) {
		g_vocalizeData[i].Init(i);
	}
}

public Plugin myinfo = {
	name =  "L4D2 Vocalize Control", 
	author = "jackzmc", 
	description = "", 
	version = PLUGIN_VERSION, 
	url = ""
};

public void OnPluginStart()
{
	EngineVersion g_Game = GetEngineVersion();
	if(g_Game != Engine_Left4Dead2)
	{
		SetFailState("This plugin is for L4D2 only.");	
	}

	cvarMaxCount = CreateConVar("sm_vocalize_count", "7", "Number of vocalizations", FCVAR_NONE, true, 1.0, false);
	cvarForgiveRate = CreateConVar("sm_vocalize_forgive_rate", "4.0", "Rate that vocalizations decay", FCVAR_NONE, true, 0.1, false);

	InitVocalizeData();

	for(int i = 0; i < sizeof(gaggedPlayers); i++) {
        gaggedPlayers[i] = new ArrayList(MAXPLAYERS - 1);
    }

	HookEvent("player_disconnect", Event_PlayerDisconnect);

	RegConsoleCmd("sm_vgag", Cmd_VGag, "Gags a player\'s vocalizations locally");
	RegConsoleCmd("sm_lvgag", Cmd_VGag, "Gags a player\'s vocalizations locally");
	AddNormalSoundHook(SoundHook);
}

public void Event_PlayerDisconnect(Event event, const char[] name, bool dontBroadcast) {
	int client = GetClientOfUserId(event.GetInt("userid"));
	if(client > 0) {
		//Clear the player's list of gagged
		gaggedPlayers[client].Clear();
		//Remove this player from any other player's gag list
		for(int i = 1; i <= MaxClients; i++) {
			int index = gaggedPlayers[i].FindValue(client);
			if(index > -1) {
				gaggedPlayers[i].Erase(index);
			}
		}
		g_vocalizeData[client].Reset();
	}
}

public Action Cmd_VGag(int client, int args) {
    if(args < 1) {
		ReplyToCommand(client, "Usage: sm_vgag <player> - vocalize gag someone for yourself only");
	} else {
		char arg1[32];
		GetCmdArg(1, arg1, sizeof(arg1));
		char target_name[MAX_TARGET_LENGTH];
		int target_list[MAXPLAYERS], target_count;
		bool tn_is_ml;
		if ((target_count = ProcessTargetString(
				arg1,
				client,
				target_list,
				MAXPLAYERS,
				COMMAND_FILTER_NO_IMMUNITY,
				target_name,
				sizeof(target_name),
				tn_is_ml)) <= 0)
		{
			ReplyToTargetError(client, target_count);
			return Plugin_Handled;
		}
		for (int i = 0; i < target_count; i++) {
            int playerIndex = gaggedPlayers[client].FindValue(target_list[i]);
            if(playerIndex > -1) {
                gaggedPlayers[client].Erase(playerIndex);
                ReplyToCommand(client, "Vocalize ungagged %N for yourself.", target_list[i]);
            }else{
                gaggedPlayers[client].Push(target_list[i]);
                ReplyToCommand(client, "Vocalize gagged %N for yourself. Type command again to ungag.", target_list[i]);
            }
		}
	}
    return Plugin_Handled;
}

Action SoundHook(int clients[MAXPLAYERS], int& numClients, char sample[PLATFORM_MAX_PATH], int& entity, int& channel, float& volume, int& level, int& pitch, int& flags, char soundEntry[PLATFORM_MAX_PATH], int& seed) {
	if(numClients > 0 && entity > 0 && entity <= MaxClients) {
		if(StrContains(sample, "survivor\\voice") > -1) {
			for(int i = 0; i < numClients; i++) {
				// PrintToConsoleAll("clients=%d entity=%N i=%d client=%N", numClients, entity, i, clients[i], sample);
                if(gaggedPlayers[clients[i]].FindValue(entity) > -1) {
					clients[i] = 0;
					// Some audio are sent 1 per player instead of one large hook
					// In such scenarios, we can just stop it entirely:
					if(numClients == 1) {
						return Plugin_Handled;
					} else if(i != numClients - 1) {
						// Swap to last in array if not already
						int swap = clients[numClients-1];
						clients[numClients-1] = clients[i];
						clients[i] = swap;
					}
					// Drop last entry in array
					numClients--;
                }
            }
		}
		
	}
	return Plugin_Continue;
}


/**
 * END GOAL: The more a user vocalizes, the quieter they get, until hard blocks
 * CURRENT GOAL: User has max number of vocalizations in a window of time, before blocked. Potentially, per-vocalization
 * NEW GOAL: User can vocalize upto N times, every vocalization during block reseets
 */

public Action OnVocalizeCommand(int client, const char[] vocalize, int initiator) {
	PrintToServer("client=%d vocalize=%s init=%d", client, vocalize, initiator);
	if(initiator == client) {
		if(!g_vocalizeData[client].CanVocalize()) {
			PrintToConsoleAll("[VocalizeControl] %N ratelimited (%d over, %s)", client, g_vocalizeData[client].count - cvarMaxCount.IntValue, vocalize);
			return Plugin_Stop;
		}
	}
	return Plugin_Continue;
}
