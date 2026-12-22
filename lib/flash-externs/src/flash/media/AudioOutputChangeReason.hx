package flash.media;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract AudioOutputChangeReason(String) from String to String
{
	public var DEVICE_CHANGE = "deviceChange";
	public var USER_SELECTION = "userSelection";
}
#else
typedef AudioOutputChangeReason = openfl.media.AudioOutputChangeReason;
#end
