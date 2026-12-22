package openfl.media;

#if !flash
#if !openfljs
/**
	The AudioOutputChangeReason class is an enumeration of the values of the
	`AudioOutputChangeEvent.reason` property, which says why the audio output
	changed.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract AudioOutputChangeReason(Null<Int>)
{
	/**
		A device was added or removed, or the system chose another one.
	**/
	public var DEVICE_CHANGE = 0;

	/**
		A device was chosen with `AudioDeviceManager.selectedDeviceIndex`.
	**/
	public var USER_SELECTION = 1;

	@:from private static function fromString(value:String):AudioOutputChangeReason
	{
		return switch (value)
		{
			case "deviceChange": DEVICE_CHANGE;
			case "userSelection": USER_SELECTION;
			default: null;
		}
	}

	@:to private function toString():String
	{
		return switch (cast this : AudioOutputChangeReason)
		{
			case AudioOutputChangeReason.DEVICE_CHANGE: "deviceChange";
			case AudioOutputChangeReason.USER_SELECTION: "userSelection";
			default: null;
		}
	}
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract AudioOutputChangeReason(String) from String to String
{
	public var DEVICE_CHANGE = "deviceChange";
	public var USER_SELECTION = "userSelection";
}
#end
#else
typedef AudioOutputChangeReason = flash.media.AudioOutputChangeReason;
#end
