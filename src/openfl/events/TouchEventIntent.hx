package openfl.events;

#if !flash
/**
	The TouchEventIntent class provides the values of the `touchIntent` property
	of the TouchEvent class, which says what touched the device.

	@see `openfl.events.TouchEvent`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract TouchEventIntent(String) from String to String
{
	/**
		The eraser of a stylus.
	**/
	public var ERASER = "eraser";

	/**
		The tip of a stylus.
	**/
	public var PEN = "pen";

	/**
		A finger, or anything else the device does not name.
	**/
	public var UNKNOWN = "unknown";
}
#else
typedef TouchEventIntent = flash.events.TouchEventIntent;
#end
