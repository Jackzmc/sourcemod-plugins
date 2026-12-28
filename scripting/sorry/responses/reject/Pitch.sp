static char STORE_KEY[] = "Pitch";

/**
 * @param apologizer is apologizing to target
 * @param target the one that picked this response outcome for the apologizer
 * @param eventId id of event or blank string
 **/
// Use SorryStore[apologizer] to record data
void Pitch_OnActivate(int apologizer, int target, const char[] eventId) {
    // Lower current pitch, cap at 0.5
    float pitch;
    SorryStore[apologizer].GetValue(STORE_KEY, pitch);
    pitch -= GetRandomFloat(0.5, 0.85);
    if(pitch < 0.5) pitch = 0.5;

    float duration = GetRandomFloat(60.0, 200.0);
    SorryStore[apologizer].SetValue(STORE_KEY, pitch);

    PrintToConsoleAll("Sorry: new pitch (%.2f) for %N", pitch, apologizer);

    PerformScene(apologizer, "PlayerLaugh", "", 0.0, pitch, target);

    CreateTimer(duration, Timer_ClearPitch, GetClientUserId(apologizer));
}

Action Timer_ClearPitch(Handle h, int userid) {
    int client = GetClientOfUserId(userid);
    if(client > 0) {
        SorryStore[client].Remove(STORE_KEY);
    }
    return Plugin_Handled;
}

Action Pitch_OnVocalize(int scene, int initiator, int actor, float &pitch) {
    if(SorryStore[actor].ContainsKey(STORE_KEY)) {
        SorryStore[actor].GetValue(STORE_KEY, pitch);
        return Plugin_Changed;
    }
    return Plugin_Continue;
}
