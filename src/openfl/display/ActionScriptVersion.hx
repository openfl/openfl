package openfl.display;

#if !flash
/**
	The ActionScriptVersion class provides the values of the
	`actionScriptVersion` property of the LoaderInfo class: the version of the
	ActionScript language that a loaded SWF file is written in.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract ActionScriptVersion(UInt) from UInt to UInt
{
	/**
		ActionScript 2.0 or earlier.
	**/
	public var ACTIONSCRIPT2 = 2;

	/**
		ActionScript 3.0. It is the version of everything OpenFL runs, since
		the program is written against the ActionScript 3.0 API.
	**/
	public var ACTIONSCRIPT3 = 3;
}
#else
typedef ActionScriptVersion = flash.display.ActionScriptVersion;
#end
