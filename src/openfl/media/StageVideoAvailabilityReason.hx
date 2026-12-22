package openfl.media;

#if !flash
#if !openfljs
/**
	The StageVideoAvailabilityReason class is an enumeration of the values of
	the `StageVideoAvailabilityEvent.reason` property.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract StageVideoAvailabilityReason(Null<Int>)
{
	/**
		The driver of the graphics hardware is too old.
	**/
	public var DRIVER_TOO_OLD = 0;

	/**
		Stage video is available.
	**/
	public var NO_ERROR = 1;

	/**
		The platform has no stage video, or its graphics hardware cannot show
		it.
	**/
	public var UNAVAILABLE = 2;

	/**
		The user turned off the use of graphics hardware.
	**/
	public var USER_DISABLED = 3;

	/**
		The window mode of the application has no stage video.
	**/
	public var WMODE_INCOMPATIBLE = 4;

	@:from private static function fromString(value:String):StageVideoAvailabilityReason
	{
		return switch (value)
		{
			case "driverTooOld": DRIVER_TOO_OLD;
			case "noError": NO_ERROR;
			case "unavailable": UNAVAILABLE;
			case "userDisabled": USER_DISABLED;
			case "wModeIncompatible": WMODE_INCOMPATIBLE;
			default: null;
		}
	}

	@:to private function toString():String
	{
		return switch (cast this : StageVideoAvailabilityReason)
		{
			case StageVideoAvailabilityReason.DRIVER_TOO_OLD: "driverTooOld";
			case StageVideoAvailabilityReason.NO_ERROR: "noError";
			case StageVideoAvailabilityReason.UNAVAILABLE: "unavailable";
			case StageVideoAvailabilityReason.USER_DISABLED: "userDisabled";
			case StageVideoAvailabilityReason.WMODE_INCOMPATIBLE: "wModeIncompatible";
			default: null;
		}
	}
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract StageVideoAvailabilityReason(String) from String to String
{
	public var DRIVER_TOO_OLD = "driverTooOld";
	public var NO_ERROR = "noError";
	public var UNAVAILABLE = "unavailable";
	public var USER_DISABLED = "userDisabled";
	public var WMODE_INCOMPATIBLE = "wModeIncompatible";
}
#end
#else
typedef StageVideoAvailabilityReason = flash.media.StageVideoAvailabilityReason;
#end
