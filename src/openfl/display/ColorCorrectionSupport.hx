package openfl.display;

#if !flash
/**
	The ColorCorrectionSupport class provides values for the
	`Stage.colorCorrectionSupport` property.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract ColorCorrectionSupport(String) from String to String
{
	/**
		Color correction is supported, but off by default.
	**/
	public var DEFAULT_OFF = "defaultOff";

	/**
		Color correction is supported, and on by default.
	**/
	public var DEFAULT_ON = "defaultOn";

	/**
		Color correction is not supported by the host.
	**/
	public var UNSUPPORTED = "unsupported";
}
#else
typedef ColorCorrectionSupport = flash.display.ColorCorrectionSupport;
#end
