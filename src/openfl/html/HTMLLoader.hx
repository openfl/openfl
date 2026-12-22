package openfl.html;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.display.DisplayObject;
#if sys
import openfl.display.NativeWindowInitOptions;
#end
import openfl.display.Sprite;
import openfl.errors.IllegalOperationError;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.net.URLRequest;
import openfl.system.ApplicationDomain;

/**
	An HTMLLoader object is a display object that shows a web page, whose scripts
	and scripts of the application can use each other's objects.

	_OpenFL target support:_ This feature is not supported on any target, and
	`isSupported` is `false`, as with AIR on a mobile device. The web views of
	the systems are not display objects, and do not let another program into the
	objects of a page. An HTMLLoader object can be created and put on the display
	list, but it has no size, shows and loads nothing, dispatches no event, and
	its properties do not change.

	To show a page, use `openfl.media.StageWebView`. It runs a script in the
	page with a `javascript:` URL.

	@event complete                Dispatched when the page has been loaded,
								   with everything in it.
	@event htmlBoundsChange        Dispatched when `contentWidth` or
								   `contentHeight` has changed.
	@event htmlDOMInitialize       Dispatched when the document of a page has
								   been created, before anything is in it.
	@event htmlRender              Dispatched when the page has been drawn.
	@event locationChange          Dispatched when `location` has changed.
	@event locationChanging        Dispatched before the page goes to another
								   location by itself.
	@event scroll                  Dispatched when the page has been scrolled.
	@event uncaughtScriptException Dispatched when a script in the page throws
								   something that nothing catches.

	@see `openfl.media.StageWebView`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class HTMLLoader extends Sprite
{
	/**
		Whether the HTMLLoader class is supported on the current platform. It is
		`false` with OpenFL.
	**/
	public static var isSupported(get, never):Bool;

	/**
		Whether a page can show PDF files: one of the values of the
		HTMLPDFCapability class.

		@see `openfl.html.HTMLPDFCapability`
	**/
	public static var pdfCapability(get, never):Int;

	/**
		Whether a page can show SWF files: one of the values of the
		HTMLSWFCapability class.

		@see `openfl.html.HTMLSWFCapability`
	**/
	public static var swfCapability(get, never):Int;

	/**
		Whether the system asks the user for a name and a password when a server
		wants them.
	**/
	public var authenticate(get, set):Bool;

	/**
		Whether answers to the requests of the page are kept in the cache.
	**/
	public var cacheResponse(get, set):Bool;

	/**
		The height of the whole page, in pixels, with what does not fit in
		`height`.
	**/
	public var contentHeight(get, never):Float;

	/**
		The width of the whole page, in pixels, with what does not fit in
		`width`.
	**/
	public var contentWidth(get, never):Float;

	/**
		Whether the page has anything that can take the focus.
	**/
	public var hasFocusableContent(get, never):Bool;

	/**
		The number of pages in the history, both those before and those after the
		current one.
	**/
	public var historyLength(get, never):UInt;

	/**
		The position of the current page in the history. Set it to go to another
		one.
	**/
	public var historyPosition(get, set):UInt;

	/**
		The object that decides what happens when a script in the page uses its
		window, such as to open another one.
	**/
	public var htmlHost(get, set):HTMLHost;

	/**
		How long to wait for the server, in milliseconds, before a request fails.
		0 is as long as the system does.
	**/
	public var idleTimeout(get, set):Float;

	/**
		Whether the page has been loaded, with everything in it.
	**/
	public var loaded(get, never):Bool;

	/**
		The URL of the page.
	**/
	public var location(get, never):String;

	/**
		Whether cookies are kept and sent.
	**/
	public var manageCookies(get, set):Bool;

	/**
		Whether links in the page open in the browser of the system, and not in
		this object.
	**/
	public var navigateInSystemBrowser(get, set):Bool;

	/**
		Whether a page that has no background is white. If it is `false`, what is
		below this object shows through.
	**/
	public var paintsDefaultBackground(get, set):Bool;

	/**
		Whether a page from `loadString()` may do what the application may.
	**/
	public var placeLoadStringContentInApplicationSandbox(get, set):Bool;

	/**
		The application domain where `window.runtime` in the page looks for
		classes.
	**/
	public var runtimeApplicationDomain(get, set):ApplicationDomain;

	/**
		How far the page is scrolled to the right, in pixels.
	**/
	public var scrollH(get, set):Float;

	/**
		How far the page is scrolled down, in pixels.
	**/
	public var scrollV(get, set):Float;

	/**
		The text encoding of a page that does not say its own.
	**/
	public var textEncodingFallback(get, set):String;

	/**
		The text encoding that is used whatever the page says, or `null` for
		none.
	**/
	public var textEncodingOverride(get, set):String;

	/**
		Whether the requests of the page may be answered from the cache.
	**/
	public var useCache(get, set):Bool;

	/**
		The name this object gives itself in requests.
	**/
	public var userAgent(get, set):String;

	/**
		The `window` object of the page. A script of the application can use it
		as one of the page can.
	**/
	public var window(get, never):Dynamic;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(HTMLLoader, {
			"isSupported": {
				get: function() return HTMLLoader.get_isSupported()
			},
			"pdfCapability": {
				get: function() return HTMLLoader.get_pdfCapability()
			},
			"swfCapability": {
				get: function() return HTMLLoader.get_swfCapability()
			}
		});
		untyped Object.defineProperties(HTMLLoader.prototype, {
			"authenticate": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_authenticate (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_authenticate (v); }")
			},
			"cacheResponse": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_cacheResponse (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_cacheResponse (v); }")
			},
			"contentHeight": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_contentHeight (); }")
			},
			"contentWidth": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_contentWidth (); }")
			},
			"hasFocusableContent": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_hasFocusableContent (); }")
			},
			"historyLength": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_historyLength (); }")
			},
			"historyPosition": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_historyPosition (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_historyPosition (v); }")
			},
			"htmlHost": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_htmlHost (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_htmlHost (v); }")
			},
			"idleTimeout": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_idleTimeout (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_idleTimeout (v); }")
			},
			"loaded": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_loaded (); }")
			},
			"location": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_location (); }")
			},
			"manageCookies": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_manageCookies (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_manageCookies (v); }")
			},
			"navigateInSystemBrowser": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_navigateInSystemBrowser (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_navigateInSystemBrowser (v); }")
			},
			"paintsDefaultBackground": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_paintsDefaultBackground (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_paintsDefaultBackground (v); }")
			},
			"placeLoadStringContentInApplicationSandbox": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_placeLoadStringContentInApplicationSandbox (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_placeLoadStringContentInApplicationSandbox (v); }")
			},
			"runtimeApplicationDomain": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_runtimeApplicationDomain (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_runtimeApplicationDomain (v); }")
			},
			"scrollH": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_scrollH (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_scrollH (v); }")
			},
			"scrollV": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_scrollV (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_scrollV (v); }")
			},
			"textEncodingFallback": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_textEncodingFallback (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_textEncodingFallback (v); }")
			},
			"textEncodingOverride": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_textEncodingOverride (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_textEncodingOverride (v); }")
			},
			"useCache": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_useCache (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_useCache (v); }")
			},
			"userAgent": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_userAgent (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_userAgent (v); }")
			},
			"window": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_window (); }")
			}
		});
	}
	#end

	/**
		Creates an HTMLLoader object.
	**/
	public function new()
	{
		super();
	}

	#if sys
	/**
		Opens a window with an HTMLLoader object in it, which fills it.

		@param visible           Whether the window is shown at once.
		@param windowInitOptions The options for the window, or `null` for the
								 default ones.
		@param scrollBarsVisible Whether the window has scroll bars.
		@param bounds            The position and the size of the window, or
								 `null` for the default ones.
		@return The HTMLLoader object, or `null` where the class is not
				supported.
	**/
	public static function createRootWindow(visible:Bool = true, windowInitOptions:NativeWindowInitOptions = null, scrollBarsVisible:Bool = true,
			bounds:Rectangle = null):HTMLLoader
	{
		return null;
	}
	#end

	/**
		Not for an HTMLLoader object, which has no children.

		@throws IllegalOperationError Always.
	**/
	public override function addChild(child:DisplayObject):DisplayObject
	{
		throw __noChildren();
	}

	/**
		Not for an HTMLLoader object, which has no children.

		@throws IllegalOperationError Always.
	**/
	public override function addChildAt(child:DisplayObject, index:Int):DisplayObject
	{
		throw __noChildren();
	}

	/**
		Not for an HTMLLoader object, which has no children.

		@throws IllegalOperationError Always.
	**/
	public override function areInaccessibleObjectsUnderPoint(point:Point):Bool
	{
		throw __noChildren();
	}

	/**
		Stops loading the page.
	**/
	public function cancelLoad():Void {}

	/**
		Not for an HTMLLoader object, which has no children.

		@return `false`, for the object itself too.
	**/
	public override function contains(child:DisplayObject):Bool
	{
		return false;
	}

	/**
		Not for an HTMLLoader object, which has no children.

		@throws IllegalOperationError Always.
	**/
	public override function getChildAt(index:Int):DisplayObject
	{
		throw __noChildren();
	}

	/**
		Not for an HTMLLoader object, which has no children.

		@throws IllegalOperationError Always.
	**/
	public override function getChildByName(name:String):DisplayObject
	{
		throw __noChildren();
	}

	/**
		Not for an HTMLLoader object, which has no children.

		@throws IllegalOperationError Always.
	**/
	public override function getChildIndex(child:DisplayObject):Int
	{
		throw __noChildren();
	}

	/**
		Gives a page of the history.

		@param position The position of the page in the history.
		@return A description of the page, or `null` if there is none.
	**/
	public function getHistoryAt(position:UInt):HTMLHistoryItem
	{
		return null;
	}

	/**
		Not for an HTMLLoader object, which has no children.

		@throws IllegalOperationError Always.
	**/
	public override function getObjectsUnderPoint(point:Point):Array<DisplayObject>
	{
		throw __noChildren();
	}

	/**
		Goes back to the page before the current one, if there is one.
	**/
	public function historyBack():Void {}

	/**
		Goes forward to the page after the current one, if there is one.
	**/
	public function historyForward():Void {}

	/**
		Goes to another page of the history.

		@param steps The number of pages to go forward, or back if it is
					 negative.
	**/
	public function historyGo(steps:Int):Void {}

	/**
		Loads a page.

		@param urlRequestToLoad The request for the page.
	**/
	public function load(urlRequestToLoad:URLRequest):Void {}

	/**
		Shows a string as a page.

		@param htmlContent The page.
	**/
	public function loadString(htmlContent:String):Void {}

	/**
		Loads the current page again.
	**/
	public function reload():Void {}

	/**
		Not for an HTMLLoader object, which has no children.

		@throws IllegalOperationError Always.
	**/
	public override function removeChild(child:DisplayObject):DisplayObject
	{
		throw __noChildren();
	}

	/**
		Not for an HTMLLoader object, which has no children.

		@throws IllegalOperationError Always.
	**/
	public override function removeChildAt(index:Int):DisplayObject
	{
		throw __noChildren();
	}

	/**
		Not for an HTMLLoader object, which has no children.

		@throws IllegalOperationError Always.
	**/
	public override function setChildIndex(child:DisplayObject, index:Int):Void
	{
		throw __noChildren();
	}

	/**
		Not for an HTMLLoader object, which has no children.

		@throws IllegalOperationError Always.
	**/
	public override function swapChildren(child1:DisplayObject, child2:DisplayObject):Void
	{
		throw __noChildren();
	}

	/**
		Not for an HTMLLoader object, which has no children.

		@throws IllegalOperationError Always.
	**/
	public override function swapChildrenAt(index1:Int, index2:Int):Void
	{
		throw __noChildren();
	}

	@:noCompletion private function __noChildren():IllegalOperationError
	{
		return new IllegalOperationError("Error #2037: Functions called in incorrect sequence, or earlier call was unsuccessful.", 2037);
	}

	// Get & Set Methods
	@:noCompletion private static function get_isSupported():Bool
	{
		return false;
	}

	@:noCompletion private static function get_pdfCapability():Int
	{
		return HTMLPDFCapability.ERROR_INSTALLED_READER_NOT_FOUND;
	}

	@:noCompletion private static function get_swfCapability():Int
	{
		return HTMLSWFCapability.ERROR_INSTALLED_PLAYER_NOT_FOUND;
	}

	@:noCompletion private function get_authenticate():Bool
	{
		return false;
	}

	@:noCompletion private function set_authenticate(value:Bool):Bool
	{
		return value;
	}

	@:noCompletion private function get_cacheResponse():Bool
	{
		return false;
	}

	@:noCompletion private function set_cacheResponse(value:Bool):Bool
	{
		return value;
	}

	@:noCompletion private function get_contentHeight():Float
	{
		return 0;
	}

	@:noCompletion private function get_contentWidth():Float
	{
		return 0;
	}

	@:noCompletion private function get_hasFocusableContent():Bool
	{
		return false;
	}

	@:noCompletion private function get_historyLength():UInt
	{
		return 0;
	}

	@:noCompletion private function get_historyPosition():UInt
	{
		return 0;
	}

	@:noCompletion private function set_historyPosition(value:UInt):UInt
	{
		return value;
	}

	@:noCompletion private function get_htmlHost():HTMLHost
	{
		return null;
	}

	@:noCompletion private function set_htmlHost(value:HTMLHost):HTMLHost
	{
		return value;
	}

	@:noCompletion private function get_idleTimeout():Float
	{
		return 0;
	}

	@:noCompletion private function set_idleTimeout(value:Float):Float
	{
		return value;
	}

	@:noCompletion private function get_loaded():Bool
	{
		return false;
	}

	@:noCompletion private function get_location():String
	{
		return null;
	}

	@:noCompletion private function get_manageCookies():Bool
	{
		return false;
	}

	@:noCompletion private function set_manageCookies(value:Bool):Bool
	{
		return value;
	}

	@:noCompletion private function get_navigateInSystemBrowser():Bool
	{
		return false;
	}

	@:noCompletion private function set_navigateInSystemBrowser(value:Bool):Bool
	{
		return value;
	}

	@:noCompletion private function get_paintsDefaultBackground():Bool
	{
		return false;
	}

	@:noCompletion private function set_paintsDefaultBackground(value:Bool):Bool
	{
		return value;
	}

	@:noCompletion private function get_placeLoadStringContentInApplicationSandbox():Bool
	{
		return false;
	}

	@:noCompletion private function set_placeLoadStringContentInApplicationSandbox(value:Bool):Bool
	{
		return value;
	}

	@:noCompletion private function get_runtimeApplicationDomain():ApplicationDomain
	{
		return null;
	}

	@:noCompletion private function set_runtimeApplicationDomain(value:ApplicationDomain):ApplicationDomain
	{
		return value;
	}

	@:noCompletion private function get_scrollH():Float
	{
		return 0;
	}

	@:noCompletion private function set_scrollH(value:Float):Float
	{
		return value;
	}

	@:noCompletion private function get_scrollV():Float
	{
		return 0;
	}

	@:noCompletion private function set_scrollV(value:Float):Float
	{
		return value;
	}

	@:noCompletion private function get_textEncodingFallback():String
	{
		return null;
	}

	@:noCompletion private function set_textEncodingFallback(value:String):String
	{
		return value;
	}

	@:noCompletion private function get_textEncodingOverride():String
	{
		return null;
	}

	@:noCompletion private function set_textEncodingOverride(value:String):String
	{
		return value;
	}

	@:noCompletion private function get_useCache():Bool
	{
		return false;
	}

	@:noCompletion private function set_useCache(value:Bool):Bool
	{
		return value;
	}

	@:noCompletion private function get_userAgent():String
	{
		return null;
	}

	@:noCompletion private function set_userAgent(value:String):String
	{
		return value;
	}

	@:noCompletion private function get_window():Dynamic
	{
		return null;
	}

	@:noCompletion private override function get_height():Float
	{
		return 0;
	}

	@:noCompletion private override function set_height(value:Float):Float
	{
		return value;
	}

	@:noCompletion private override function get_numChildren():Int
	{
		return 0;
	}

	@:noCompletion private override function get_width():Float
	{
		return 0;
	}

	@:noCompletion private override function set_width(value:Float):Float
	{
		return value;
	}
}
#else
#if air
typedef HTMLLoader = flash.html.HTMLLoader;
#end
#end
