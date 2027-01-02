#pragma semicolon 1
#pragma newdecls required

/**
 * System works as follows:
 * 1. Bot is last to enter saferoom
 * 2. Find spot from saferoom door that is inside saferoom
 * 3. Have bot move to target
 * 4. If bot is within tolerance (DIST_WAIT_CLOSE_SQUARED), close door and stop
 * 5. Otherwise TIMEOUT_SEC after TIMEOUT_SEC
 */

#include <sourcemod>
#include <sdktools>
#include <jutils>
#include <smlib>
#include <left4dhooks>

// Distance bot must be to target to be considered "in" and close the door. Must be squared
#define DIST_WAIT_CLOSE_SQUARED 3025.0 // 55.0u
// Distance from door as target for bot to move to inside
#define DIST_TARGET_INSIDE 90.0
// Game time in seconds? until give up trying
#define TIMEOUT_SEC 10.0

public Plugin myinfo = {
    name =  "L4D2 Bots Close Saferoom Door", 
    author = "jackzmc", 
    description = "If a bot is last in, automatically closes the saferoom door", 
    version = "1.0", 
    url = "https://github.com/Jackzmc/sourcemod-plugins"
};

public void OnPluginStart() {
    EngineVersion g_Game = GetEngineVersion();
    if(g_Game != Engine_Left4Dead && g_Game != Engine_Left4Dead2) {
        SetFailState("This plugin is for L4D/L4D2 only.");	
    }

	HookEvent("player_entered_checkpoint", OnEnterSaferoom);
}

int g_endSaferoomDoor;
// int g_iLaserIndex;

public void OnMapStart() {
    g_endSaferoomDoor = L4D_GetCheckpointLast();
	// g_iLaserIndex = PrecacheModel("materials/sprites/laserbeam.vmt", true);

    for(int i = 1; i <= MaxClients; i++) {
        if(IsClientInGame(i) && GetClientTeam(i) == 2 && IsFakeClient(i)) {
            L4D2_CommandABot(i, 0, BOT_CMD_RESET);
        } 
    }
}

void OnEnterSaferoom(Event event, const char[] name, bool dontBroadcast) {
    if(g_endSaferoomDoor <= 0 || !IsValidEntity(g_endSaferoomDoor)) return;


	int userid = event.GetInt("userid");
	int client = GetClientOfUserId(userid);
	if(client > 0 
        && client <= MaxClients 
        && GetClientTeam(client) == 2 
        && IsFakeClient(client)
        && AllInEndSaferoom(client)
    ) {
        // Last survivor in saferoom
        float pos[3], end[3];
        
        GetEntPropVector(g_endSaferoomDoor, Prop_Send, "m_vecOrigin", pos);
        if(!FindInsidePosition(pos, end)) {
            PrintToConsoleAll("Bot Saferoom Door: Could not find inside position");
            return;
        }
        PrintToConsoleAll("Bot Saferoom Door: Attempting with %N (%d)", client, client);
        // TE_SetupBeamPoints(pos, end, g_iLaserIndex, 0, 0, 0, 10.0, 1.0, 5.0, 0, 1.0, { 255, 255, 255 , 255 }, 1);
        // TE_SendToAll();

        // Effect_DrawBeamBoxRotatableToAll(end, { -10.0, -10.0, 0.0 }, { 10.0, 10.0, 10.0 }, NULL_VECTOR, g_iLaserIndex, 0, 0, 0, 15.0, 0.1, 0.1, 0, 0.0, { 255, 128, 255, 255 }, 0);

        L4D2_CommandABot(client, 0, BOT_CMD_MOVE, end);
        
        DataPack pack;
        CreateDataTimer(0.3, Timer_CloseOnReached, pack, TIMER_REPEAT);
        pack.WriteCell(client);
        pack.WriteFloat(GetGameTime() + TIMEOUT_SEC);
        pack.WriteFloatArray(end, 3);

	}
}

// Brute force check of all axis four axises to find a position inside saferoom
bool FindInsidePosition(const float origin[3], float out[3]) {
    float ang[3];
    for(int i = 0; i < 4; i++) {
        ang[1] = 90.0 * i;
        GetHorizontalPositionFromOrigin(origin, ang, DIST_TARGET_INSIDE, out);
        if(L4D_IsPositionInLastCheckpoint(out)) {
            return true;
        }
    }
    return false;
}

Action Timer_CloseOnReached(Handle h, DataPack pack) {
    pack.Reset();
    int client = pack.ReadCell();
    if(!IsClientInGame(client) || !IsPlayerAlive(client)) return Plugin_Stop;
    float endTime = pack.ReadFloat();
    if(GetGameTime() >= endTime) {
        L4D2_CommandABot(client, 0, BOT_CMD_RESET);
        PrintToConsoleAll("Bot Saferoom Door: Timed out");
        return Plugin_Stop;
    }
    float targetPos[3], clientPos[3];
    pack.ReadFloatArray(targetPos, 3);
    GetClientEyePosition(client, clientPos);

    float distance = GetVectorDistance(clientPos, targetPos, true);
    // PrintToServer("d: %f (t:%f)", distance, DIST_WAIT_CLOSE_SQUARED);
    if(distance <= DIST_WAIT_CLOSE_SQUARED) {
        PrintToConsoleAll("Bot Saferoom Door: %N closed", client);
        AcceptEntityInput(g_endSaferoomDoor, "Close");
        L4D2_CommandABot(client, 0, BOT_CMD_RESET);
        return Plugin_Stop;
    }
    return Plugin_Continue;
}

bool AllInEndSaferoom(int ignore) {
    // return true;
    for(int i = 1; i <= MaxClients; i++) {
        if(ignore != i && IsClientInGame(i) && GetClientTeam(i) == 2) {
            if(!L4D_IsInLastCheckpoint(i)) {
                return false;
            }
        } 
    }
    return true;
}