package openfl.text.engine;

#if !flash
/**
	The FontLookup class is an enumeration of constant values for the `fontLookup`
	property of the FontDescription class. It says where the font comes from.

	@see `openfl.text.engine.FontDescription.fontLookup`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract FontLookup(String) from String to String
{
	/**
		Uses a font that is installed on the device. This is the default.
	**/
	public var DEVICE = "device";

	/**
		Uses a font that the program brings with it.
	**/
	public var EMBEDDED_CFF = "embeddedCFF";
}
#else
typedef FontLookup = flash.text.engine.FontLookup;
#end
