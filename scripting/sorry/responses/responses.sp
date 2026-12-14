// enum def in def.sp
#include "accept/FreeRevive.sp"
#include "accept/UltimateSacrifice.sp"
#include "accept/SpeedBoost.sp"
#include "accept/HealingZombies.sp"
#include "accept/Ammo.sp"
#include "accept/DepBlessing.sp"
#include "accept/Gamble.sp"
#include "accept/Delivery.sp"

#include "neutral/UnoReverse.sp"
#include "neutral/ThirdParty.sp"

#include "reject/RandomProp.sp"
#include "reject/BecomeDisgruntled.sp"
#include "reject/spin.sp"
#include "reject/CarAlarm.sp"
#include "reject/Explode.sp"
#include "reject/BecomeRandomPeanut.sp"
#include "reject/RockDrop.sp"
#include "reject/Burn.sp"
#include "reject/StealItem.sp"
#include "reject/Spook.sp"
#include "reject/Gnome.sp"
#include "reject/Kidnap.sp"
#include "reject/Sideways.sp"
#include "reject/Airstrike.sp"
#include "reject/Torment.sp"
#include "reject/Chained.sp"
#include "reject/DanceDance.sp"
#include "reject/Jail.sp"
#include "reject/Pitch.sp"

void RegisterResponses() {
	// ACCEPT
	ResponseBuilder(Sorry_AcceptFreeRevive, Type_Accept, FreeRevive_OnActivate);
	ResponseBuilder(Sorry_AcceptSpeedBoost, Type_Accept, SpeedBoost_OnActivate);
	ResponseBuilder(Sorry_AcceptHealingZombies, Type_Accept, HealingZombies_OnActivate);
	ResponseBuilder(Sorry_AcceptAmmo, Type_Accept, Ammo_OnActivate);
	ResponseBuilder(Sorry_AcceptDepBlessing, Type_Accept, DepBlessing_OnActivate);
	ResponseBuilder(Sorry_AcceptGamble, Type_Accept, Gamble_OnActivate);
	ResponseBuilder(Sorry_AcceptDelivery, Type_Accept, Delivery_OnActivate);

	// NEUTRAL
	ResponseBuilder(Sorry_ThirdParty, Type_Neutral, ThirdParty_OnActivate);
	ResponseBuilder(Sorry_UnoReverse, Type_Neutral, UnoReverse_OnActivate);

	// REJECT
	ResponseBuilder(Sorry_RejectGnome, Type_Reject, Gnome_OnActivate)
		.OnPlayerRunCmd(Gnome_OnPlayerRunCmd)
		.OnClientSayCommand(Gnome_OnClientSayCommand);
    ResponseBuilder(Sorry_RejectBecomeDisgruntled, Type_Reject, BecomeDisgruntled_OnActivate)
		.OnClientSayCommand(BecomeDisgruntled_OnClientSayCommand);
	ResponseBuilder(Sorry_RejectBecomeRandomPeanut, Type_Reject, BecomeRandomPeanut_OnActivate)
		.OnPlayerRunCmd(BecomeRandomPeanut_OnPlayerRunCmd);
	ResponseBuilder(Sorry_RejectKidnap, Type_Reject, Kidnap_OnActivate);
	ResponseBuilder(Sorry_RejectSideways, Type_Reject, Sideways_OnActivate);
	ResponseBuilder(Sorry_RejectProp, Type_Reject, RandomProp_OnActivate)
		.OnPlayerRunCmd(RandomProp_OnPlayerRunCmd);
	ResponseBuilder(Sorry_RejectAirstrike, Type_Reject, Airstrike_OnActivate)
		.OnTakeDamage(Airstrike_OnTakeDamage);
	ResponseBuilder(Sorry_RejectTorment, Type_Reject, Torment_OnActivate);
	ResponseBuilder(Sorry_RejectChained, Type_Reject, Chained_OnActivate)
		.OnPlayerRunCmd(Chained_OnPlayerRunCmd);
	ResponseBuilder(Sorry_RejectDanceDance, Type_Reject, DanceDance_OnActivate)
		.OnPlayerRunCmd(DanceDance_OnPlayerRunCmd);
	ResponseBuilder(Sorry_RejectCage, Type_Reject, Jail_OnActivate)
		.OnPlayerRunCmd(Jail_OnPlayerRunCmd);
	ResponseBuilder(Sorry_RejectPitch, Type_Reject, Pitch_OnActivate)
		.OnSceneStarted(Pitch_OnVocalize);
}