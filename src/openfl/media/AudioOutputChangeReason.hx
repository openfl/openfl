package openfl.media;

#if !flash
/**
	The AudioOutputChangeReason class is an enumeration of the values of the
	`AudioOutputChangeEvent.reason` property, which says why the audio output
	changed.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract AudioOutputChangeReason(String) from String to String
{
	/**
		A device was added or removed, or the system chose another one.
	**/
	public var DEVICE_CHANGE = "deviceChange";

	/**
		A device was chosen with `AudioDeviceManager.selectedDeviceIndex`.
	**/
	public var USER_SELECTION = "userSelection";
}
#else
typedef AudioOutputChangeReason = flash.media.AudioOutputChangeReason;
#end
