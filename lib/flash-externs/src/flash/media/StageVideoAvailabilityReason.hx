package flash.media;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract StageVideoAvailabilityReason(String) from String to String
{
	public var DRIVER_TOO_OLD = "driverTooOld";
	public var NO_ERROR = "noError";
	public var UNAVAILABLE = "unavailable";
	public var USER_DISABLED = "userDisabled";
	public var WMODE_INCOMPATIBLE = "wModeIncompatible";
}
#else
typedef StageVideoAvailabilityReason = openfl.media.StageVideoAvailabilityReason;
#end
