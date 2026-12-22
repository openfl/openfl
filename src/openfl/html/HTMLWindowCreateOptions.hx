package openfl.html;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	The HTMLWindowCreateOptions class has what a page asked for when it opened a
	window with `window.open()`. An HTMLHost object gets it in its
	`createWindow()` method, which decides what to do with it.

	@see `openfl.html.HTMLHost.createWindow()`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class HTMLWindowCreateOptions
{
	/**
		Whether the window fills the screen.
	**/
	public var fullscreen:Bool = false;

	/**
		The height of the window, or `NaN` if the page does not say.
	**/
	public var height:Float = Math.NaN;

	/**
		Whether the window has a location bar.
	**/
	public var locationBarVisible:Bool = false;

	/**
		Whether the window has a menu bar.
	**/
	public var menuBarVisible:Bool = false;

	/**
		Whether the user can resize the window.
	**/
	public var resizable:Bool = false;

	/**
		Whether the window has scroll bars. `true` by default.
	**/
	public var scrollBarsVisible:Bool = true;

	/**
		Whether the window has a status bar.
	**/
	public var statusBarVisible:Bool = false;

	/**
		Whether the window has a tool bar.
	**/
	public var toolBarVisible:Bool = false;

	/**
		The width of the window, or `NaN` if the page does not say.
	**/
	public var width:Float = Math.NaN;

	/**
		The horizontal position of the window on the screen, or `NaN` if the
		page does not say.
	**/
	public var x:Float = Math.NaN;

	/**
		The vertical position of the window on the screen, or `NaN` if the page
		does not say.
	**/
	public var y:Float = Math.NaN;

	/**
		Creates an HTMLWindowCreateOptions object.
	**/
	public function new() {}
}
#else
#if air
typedef HTMLWindowCreateOptions = flash.html.HTMLWindowCreateOptions;
#end
#end
