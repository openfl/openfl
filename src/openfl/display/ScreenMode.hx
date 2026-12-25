package openfl.display;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
import lime.system.DisplayMode;

/**
	The ScreenMode object provides information about the width, height and refresh rate of a Screen.

	When targeting AIR, a program needs SWF version 42 or newer for it, which is
	`<app swf-version="31"/>` in _project.xml_.
**/
class ScreenMode
{
	/**
		The color depth of the ScreenMode, in bits for each pixel.

		_OpenFL target support:_ Except when targeting AIR, this is always 32, as
		Lime's screen modes have 32 bits for each pixel.
	**/
	public var colorDepth(get, never):Int;

	/**
		The screen height of the ScreenMode in pixels.
	**/
	public var height(get, null):Int;

	/**
		The screen refresh rate of the ScreenMode in hertz.
	**/
	public var refreshRate(get, null):Int;

	/**
		The screen width of the ScreenMode in pixels.
	 */
	public var width(get, null):Int;

	private function get_colorDepth():Int
	{
		return 32;
	}

	private function get_height():Int
	{
		return _displayMode.height;
	}

	private function get_refreshRate():Int
	{
		return _displayMode.refreshRate;
	}

	private function get_width():Int
	{
		return _displayMode.width;
	}

	private var _displayMode:DisplayMode;

	private function new(displayMode:DisplayMode)
	{
		_displayMode = displayMode;
	}
}
#else
#if air
typedef ScreenMode = flash.display.ScreenMode;
#end
#end
