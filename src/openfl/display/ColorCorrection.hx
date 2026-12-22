package openfl.display;

#if !flash
/**
	The ColorCorrection class provides values for the `Stage.colorCorrection`
	property.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract ColorCorrection(String) from String to String
{
	/**
		Uses the host's default color correction. For a web player the host is
		usually the browser.
	**/
	public var DEFAULT = "default";

	/**
		Turns off color correction, whatever the default of the host is.
	**/
	public var OFF = "off";

	/**
		Turns on color correction, whatever the default of the host is.
	**/
	public var ON = "on";
}
#else
typedef ColorCorrection = flash.display.ColorCorrection;
#end
