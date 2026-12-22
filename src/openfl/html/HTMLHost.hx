package openfl.html;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.errors.TypeError;
import openfl.geom.Rectangle;

/**
	An HTMLHost object decides what happens when the script of a page in an
	HTMLLoader object uses its window, such as when it sets `window.status` or
	`document.title`, or calls `window.open()` or `window.close()`.

	To handle them, extend this class, override the methods for what the
	application cares about, and set `HTMLLoader.htmlHost` to an instance.

	_OpenFL target support:_ OpenFL has no HTMLLoader that shows a page, so
	nothing calls these methods, and `htmlLoader` is `null`.

	@see `openfl.html.HTMLLoader.htmlHost`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class HTMLHost
{
	/**
		The HTMLLoader object whose `htmlHost` property is this object, or
		`null` if there is none.
	**/
	public var htmlLoader(get, never):HTMLLoader;

	/**
		What the properties of the window that have to do with its position and
		size stand for, such as `window.screenX` and `window.outerWidth`, and
		what `window.moveTo()` and `window.resizeTo()` set. By default it is the
		position and size of the native window the HTMLLoader object is in, and
		`null` if there is none.
	**/
	public var windowRect(get, set):Rectangle;

	@:noCompletion private var __defaultBehaviors:Bool;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(HTMLHost.prototype, {
			"htmlLoader": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_htmlLoader (); }")},
			"windowRect": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_windowRect (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_windowRect (v); }")
			},
		});
	}
	#end

	/**
		Creates an HTMLHost object.

		@param defaultBehaviors Whether the methods of this class do anything.
								When it is `false`, a page can do nothing to the
								window that a subclass does not do for it.
	**/
	public function new(defaultBehaviors:Bool = true)
	{
		__defaultBehaviors = defaultBehaviors;
	}

	/**
		Called when a page calls `window.open()`. Override it to choose where the
		new page is shown.

		@param windowCreateOptions What the page asked for.
		@return The HTMLLoader object to show the new page in, or `null` for
				none. By default it is in a window of its own, from
				`HTMLLoader.createRootWindow()`, and `null` where that is not
				supported.
	**/
	public function createWindow(windowCreateOptions:HTMLWindowCreateOptions):HTMLLoader
	{
		if (__defaultBehaviors && windowCreateOptions == null)
		{
			throw new TypeError("Error #1009: Cannot access a property or method of a null object reference.", 1009);
		}

		return null;
	}

	/**
		Called when a page changes `window.location`. By default it does
		nothing.

		@param locationURL The new URL.
	**/
	public function updateLocation(locationURL:String):Void {}

	/**
		Called when a page changes `window.status`. By default it does nothing.

		@param status The new text.
	**/
	public function updateStatus(status:String):Void {}

	/**
		Called when a page changes `window.document.title`, or when its
		`<title>` element is read. By default it sets the title of the native
		window the HTMLLoader object is in.

		@param title The new title.
	**/
	public function updateTitle(title:String):Void {}

	/**
		Called when a page calls `window.blur()`. By default it does nothing.
	**/
	public function windowBlur():Void {}

	/**
		Called when a page calls `window.close()`. By default it closes the
		native window the HTMLLoader object is in.
	**/
	public function windowClose():Void {}

	/**
		Called when a page calls `window.focus()`. By default it activates the
		native window the HTMLLoader object is in.
	**/
	public function windowFocus():Void {}

	// Get & Set Methods
	@:noCompletion private function get_htmlLoader():HTMLLoader
	{
		return null;
	}

	@:noCompletion private function get_windowRect():Rectangle
	{
		return null;
	}

	@:noCompletion private function set_windowRect(value:Rectangle):Rectangle
	{
		return value;
	}
}
#else
#if air
typedef HTMLHost = flash.html.HTMLHost;
#end
#end
