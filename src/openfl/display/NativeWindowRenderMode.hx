package openfl.display;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
/**
	The NativeWindowRenderMode class defines constants for the `renderMode`
	property of the NativeWindowInitOptions object used to create a native
	window.

	@see `openfl.display.NativeWindow`
	@see `openfl.display.NativeWindowInitOptions`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract NativeWindowRenderMode(String) from String to String
{
	/**
		The window is rendered as the main window of the application is.
	**/
	public var AUTO = "auto";

	/**
		The window is rendered with software.
	**/
	public var CPU = "cpu";

	/**
		The window is rendered with hardware, and may use Stage3D.
	**/
	public var DIRECT = "direct";

	/**
		The window is rendered with hardware. Except when targeting AIR, this is
		the same as `DIRECT`.
	**/
	public var GPU = "gpu";
}
#else
#if air
typedef NativeWindowRenderMode = flash.display.NativeWindowRenderMode;
#end
#end
