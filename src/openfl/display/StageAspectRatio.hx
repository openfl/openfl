package openfl.display;

#if !flash
/**
	The StageAspectRatio class defines the values of the `newAspectRatio`
	parameter of the Stage `setAspectRatio()` method.

	@see `openfl.display.Stage.setAspectRatio()`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract StageAspectRatio(String) from String to String
{
	/**
		Every orientation of the device is allowed.
	**/
	public var ANY = "any";

	/**
		The stage is wider than it is high.
	**/
	public var LANDSCAPE = "landscape";

	/**
		The stage is higher than it is wide.
	**/
	public var PORTRAIT = "portrait";
}
#else
#if air
typedef StageAspectRatio = flash.display.StageAspectRatio;
#end
#end
