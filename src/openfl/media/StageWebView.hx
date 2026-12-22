package openfl.media;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.Lib;
import openfl.display.BitmapData;
import openfl.display.FocusDirection;
import openfl.display.Stage;
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.FocusEvent;
import openfl.events.LocationChangeEvent;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
#if (lime >= "8.4.0")
import lime.ui.MouseButton;
import lime.ui.WebView;
#end
#if sys
import openfl.filesystem.File;
#end

/**
	The StageWebView class shows a web page in an area of the stage.

	The page is not a display object. It is drawn by the web view of the system,
	above everything on the display list, and has no `alpha`, `mask`, `filters`
	or rotation. Its area is `viewPort`, in the coordinates of the stage.

	```haxe
	var webView = new StageWebView();
	webView.stage = stage;
	webView.viewPort = new Rectangle(0, 0, stage.stageWidth, stage.stageHeight);
	webView.addEventListener(Event.COMPLETE, function(_) trace(webView.title));
	webView.addEventListener(ErrorEvent.ERROR, function(event) trace(event.text));
	webView.loadURL("https://www.openfl.org");
	```

	To show a file, use its `file:` URL, as `File.url` gives it, or its native
	path. The `app:` and `app-storage:` schemes cannot be used.

	To run a script in the page, call `loadURL()` with a `javascript:` URL. The
	page can answer by going to a location that a listener for the
	`locationChanging` event knows and cancels.

	_OpenFL target support:_ This feature needs Lime 8.4 or newer. It is
	supported on Windows with the WebView2 Runtime installed, on Linux with
	WebKitGTK 4.1 installed, and on macOS, iOS and Android.

	It is supported on HTML5 too, where the page is in an `<iframe>`. The browser
	does not say where a page from another site goes: `locationChanging` is not
	dispatched, `title` and `javascript:` URLs only reach a page from
	`loadString()` or of the application's own site, there is no history to go
	back in, and `drawViewPortToBitmapData()` draws nothing.

	@event complete         Dispatched when a page has finished loading.
	@event error            Dispatched when a page could not be loaded.
	@event focusIn          Dispatched when the StageWebView object takes the
							focus.
	@event focusOut         Dispatched when the StageWebView object loses the
							focus.
	@event locationChange   Dispatched when `location` has changed.
	@event locationChanging Dispatched before the page goes to another location
							by itself. Call `preventDefault()` to stop it.

	@see `openfl.events.LocationChangeEvent`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.BitmapData)
@:access(openfl.display.Stage)
@:access(openfl.geom.Matrix)
class StageWebView extends EventDispatcher
{
	@:noCompletion private static inline var BLANK:String = "about:blank";
	@:noCompletion private static inline var SCRIPT:String = "javascript:";
	// The coordinates of a view port are 14 bit integers in AIR
	@:noCompletion private static inline var VIEW_PORT_LIMIT:Int = 8192;

	@:noCompletion private static var __focused:StageWebView;

	/**
		Whether the StageWebView class is supported on the current platform.

		Where it is not, a StageWebView object can be created, but it has no
		`stage`, `viewPort`, `location` or `title`, and shows and loads
		nothing.
	**/
	public static var isSupported(get, never):Bool;

	/**
		Whether there is a page to go back to with `historyBack()`.
	**/
	public var isHistoryBackEnabled(get, never):Bool;

	/**
		Whether there is a page to go forward to with `historyForward()`.
	**/
	public var isHistoryForwardEnabled(get, never):Bool;

	/**
		The URL of the current page. It is `"about:blank"` for a page from
		`loadString()`, and before the first page is loaded.
	**/
	public var location(get, never):String;

	/**
		Whether the user has to do something, such as to click, before media in
		the page may play. `true` by default.

		_OpenFL target support:_ Set this property before the first page is
		loaded. It can be changed on macOS, iOS, Android and Linux. On Windows
		and HTML5, as with AIR on Windows, it stays `true`.
	**/
	public var mediaPlaybackRequiresUserAction(get, set):Bool;

	/**
		The stage the page is shown on. It is `null` until it is set. To hide
		the page, set it to `null`. The page stays loaded.

		_OpenFL target support:_ When the page moves to the stage of another
		window it is loaded again, and its history is lost.
	**/
	public var stage(get, set):Stage;

	/**
		The title of the current page, as its `<title>` element has it.
	**/
	public var title(get, never):String;

	/**
		The area of the stage the page is shown in, in the coordinates of the
		stage. It is `null` until it is set, and the page is not shown before
		that. Its position and size are rounded to whole pixels.

		This is a copy of the rectangle that was set. To move the page, set the
		property again.

		@throws ArgumentError A value is negative or not a number, or the
							  rectangle does not lie between -8192 and 8191.
	**/
	public var viewPort(get, set):Rectangle;

	// How many loads were given up whose end the view may still report
	@:noCompletion private var __abortedLoads:Int;
	@:noCompletion private var __hasFailed:Bool;
	// The page from loadString(), while it is the current one
	@:noCompletion private var __html:String;
	@:noCompletion private var __isDisposed:Bool;
	@:noCompletion private var __isFocusLost:Bool;
	@:noCompletion private var __isLoading:Bool;
	// Whether the page is one the view had before it moved to another window, which AIR says nothing about
	@:noCompletion private var __isRestoring:Bool;
	@:noCompletion private var __isUsable:Bool;
	@:noCompletion private var __location:String;
	@:noCompletion private var __mediaPlaybackRequiresUserAction:Bool;
	// The URLs the application asked for and the view did not go to yet. null is one of the history.
	@:noCompletion private var __requests:Array<String>;
	@:noCompletion private var __stage:Stage;
	@:noCompletion private var __viewPort:Rectangle;
	#if (lime >= "8.4.0")
	@:noCompletion private var __webView:WebView;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperty(StageWebView, "isSupported", {get: function() return StageWebView.get_isSupported()});
		untyped Object.defineProperties(StageWebView.prototype, {
			"isHistoryBackEnabled": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_isHistoryBackEnabled (); }")
			},
			"isHistoryForwardEnabled": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_isHistoryForwardEnabled (); }")
			},
			"location": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_location (); }")
			},
			"mediaPlaybackRequiresUserAction": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_mediaPlaybackRequiresUserAction (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_mediaPlaybackRequiresUserAction (v); }")
			},
			"stage": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_stage (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_stage (v); }")
			},
			"title": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_title (); }")
			},
			"viewPort": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_viewPort (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_viewPort (v); }")
			}
		});
	}
	#end

	/**
		Creates a StageWebView object. It is not shown until `stage` and
		`viewPort` are set, and a page is loaded.

		@param useNative Whether to use the web view of the system rather than
						 the one AIR has of its own. OpenFL always uses that of
						 the system.
		@param mediaPlaybackRequiresUserAction The value of the
						 `mediaPlaybackRequiresUserAction` property.
	**/
	public function new(useNative:Bool = false, mediaPlaybackRequiresUserAction:Bool = true)
	{
		super();

		__abortedLoads = 0;
		__isUsable = isSupported;
		__mediaPlaybackRequiresUserAction = true;
		__requests = [];

		if (__isUsable)
		{
			__location = BLANK;
			this.mediaPlaybackRequiresUserAction = mediaPlaybackRequiresUserAction;
		}
	}

	/**
		Gives the focus to the page. It does nothing unless `stage` and
		`viewPort` are set.

		@param direction Where the focus enters the page: at its first element
						 with `FocusDirection.TOP`, at its last one with
						 `FocusDirection.BOTTOM`, or where it was before with
						 `FocusDirection.NONE`.
	**/
	public function assignFocus(direction:FocusDirection = FocusDirection.NONE):Void
	{
		if (!__check() || __stage == null || __viewPort == null) return;

		__takeFocus();

		#if (lime >= "8.4.0")
		// A listener may have given it to something else
		if (__webView != null && __focused == this)
		{
			__webView.focus(switch (direction)
			{
				case FocusDirection.BOTTOM: BOTTOM;
				case FocusDirection.TOP: TOP;
				default: NONE;
			});
		}
		#end
	}

	/**
		Closes the page and frees what it uses. The object cannot be used after
		that: its methods and properties throw an ArgumentError.

		@throws ArgumentError The object was disposed of before.
	**/
	public function dispose():Void
	{
		if (!__check()) return;

		__leaveStage();
		__isDisposed = true;

		#if (lime >= "8.4.0")
		if (__webView != null) __webView.close();
		#end
	}

	/**
		Draws the page to a bitmap, as it is shown at the moment. The bitmap
		stays as it is before a page is loaded.

		The page does not take part in the drawing of the stage, so nothing can
		be drawn above it. To do that, draw the page to a bitmap, show the
		bitmap in its place, and set `stage` to `null` meanwhile.

		_OpenFL target support:_ On HTML5 a browser does not say what a page
		looks like, so the bitmap stays as it is.

		@param bitmap The bitmap. It has the width and the height of `viewPort`.
		@throws ArgumentError The width or the height is not that of `viewPort`,
							  or the bitmap was disposed of.
		@throws TypeError The bitmap is `null`.
	**/
	public function drawViewPortToBitmapData(bitmap:BitmapData):Void
	{
		if (bitmap == null)
		{
			throw new TypeError("Error #2007: Parameter bitmap must be non-null.", 2007);
		}

		if (__check() && !bitmap.readable)
		{
			throw new ArgumentError("Error #2015: Invalid BitmapData.", 2015);
		}

		if (__viewPort == null || bitmap.width != __viewPort.width || bitmap.height != __viewPort.height)
		{
			__throwInvalid();
		}

		#if (lime >= "8.4.0")
		var image = __webView != null ? __webView.capture().value : null;

		if (image != null)
		{
			// The picture has the pixels of the screen, which may be more than those of the stage
			var matrix = new Matrix();
			matrix.scale(bitmap.width / image.width, bitmap.height / image.height);
			bitmap.draw(BitmapData.fromImage(image), matrix, null, null, null, true);
		}
		#end
	}

	/**
		Goes back to the page before the current one. It does nothing if there is
		none.
	**/
	public function historyBack():Void
	{
		if (!__check()) return;

		#if (lime >= "8.4.0")
		if (isHistoryBackEnabled)
		{
			__requests.push(null);
			__webView.goBack();
		}
		#end
	}

	/**
		Goes forward to the page after the current one. It does nothing if there
		is none.
	**/
	public function historyForward():Void
	{
		if (!__check()) return;

		#if (lime >= "8.4.0")
		if (isHistoryForwardEnabled)
		{
			__requests.push(null);
			__webView.goForward();
		}
		#end
	}

	/**
		Shows a string as a page. `location` is `"about:blank"` for it.

		@param text     The page.
		@param mimeType The type of the page. It is taken for HTML whatever its
						type is, as by AIR on Windows.
		@throws TypeError One of the arguments is `null`.
	**/
	public function loadString(text:String, mimeType:String = "text/html"):Void
	{
		if (!__check()) return;

		__checkNull(text, "text");

		#if (lime >= "8.4.0")
		__html = text;
		__load(BLANK);
		#end
	}

	/**
		Loads the page at a URL. `location` is the URL at once.

		With a URL that starts with `"javascript:"`, this method runs the rest of
		the URL as a script in the current page, and dispatches no event.

		@param url The URL. One without a scheme is a native path, or belongs to
				   the application, as with the `app:` scheme, and cannot be
				   loaded. On HTML5 it is relative to the URL of the
				   application.
		@throws TypeError The URL is `null`.
	**/
	public function loadURL(url:String):Void
	{
		if (!__check()) return;

		__checkNull(url, "url");

		#if (lime >= "8.4.0")
		if (StringTools.startsWith(url, SCRIPT))
		{
			__createWebView();
			__webView.evaluateJavaScript(url.substr(SCRIPT.length));
			return;
		}

		__html = null;
		__load(__resolve(url));
		#end
	}

	/**
		Loads the current page again.
	**/
	public function reload():Void
	{
		if (!__check()) return;

		#if (lime >= "8.4.0")
		if (__webView == null) return;

		if (__html != null)
		{
			__load(BLANK);
		}
		else
		{
			__abort();
			__isLoading = true;
			__requests.push(__location);
			__webView.reload();
		}
		#end
	}

	/**
		Stops loading the current page.
	**/
	public function stop():Void
	{
		if (!__check()) return;

		#if (lime >= "8.4.0")
		if (__webView == null) return;

		__abort();
		__webView.stop();
		#end
	}

	/**
		Whether the object does anything. AIR leaves one that is not supported
		without errors, and gives one that was disposed of nothing but errors.
	**/
	@:noCompletion private function __check():Bool
	{
		if (__isDisposed) __throwInvalid();
		return __isUsable;
	}

	@:noCompletion private function __checkNull(value:String, parameter:String):Void
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter " + parameter + " must be non-null.", 2007);
		}
	}

	@:noCompletion private function __leaveStage():Void
	{
		if (__stage == null) return;

		__stage.removeEventListener(Event.ENTER_FRAME, __stage_onEnterFrame);
		__stage.removeEventListener(FocusEvent.FOCUS_IN, __stage_onFocusIn, true);

		if (__focused == this)
		{
			__focused = null;
			__releaseFocus();
		}

		__stage = null;
	}

	@:noCompletion private function __loseFocus():Void
	{
		__focused = null;
		dispatchEvent(new FocusEvent(FocusEvent.FOCUS_OUT));
	}

	@:noCompletion private function __roundViewPort(value:Rectangle):Rectangle
	{
		var values = [value.x, value.y, value.width, value.height];

		for (number in values)
		{
			if (!Math.isFinite(number)) __throwInvalid();
		}

		for (number in values)
		{
			if (number >= VIEW_PORT_LIMIT) __throwOutOfBounds();
		}

		if (value.x < -VIEW_PORT_LIMIT || value.y < -VIEW_PORT_LIMIT) __throwOutOfBounds();

		var rect = new Rectangle(__round(value.x), __round(value.y), __round(value.width), __round(value.height));

		if (rect.width < 0 || rect.height < 0) __throwInvalid();

		// One that is all zeros is no view port to AIR
		return rect.x == 0 && rect.y == 0 && rect.width == 0 && rect.height == 0 ? null : rect;
	}

	@:noCompletion private static function __round(value:Float):Int
	{
		// AIR rounds a half to the even number next to it
		var rounded = Math.round(value);
		return rounded - value == 0.5 && rounded % 2 != 0 ? rounded - 1 : rounded;
	}

	@:noCompletion private function __takeFocus():Void
	{
		if (__focused != null && __focused != this) __focused.__loseFocus();

		__focused = this;
		__isFocusLost = false;
		__stage.focus = null;
		dispatchEvent(new FocusEvent(FocusEvent.FOCUS_IN));
	}

	@:noCompletion private function __throwInvalid():Void
	{
		throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
	}

	@:noCompletion private function __throwOutOfBounds():Void
	{
		throw new ArgumentError("Error #2006: The supplied index is out of bounds.", 2006);
	}

	@:noCompletion private function __releaseFocus():Void
	{
		#if (lime >= "8.4.0" && lime_cffi && !android)
		// The keyboard would stay with the page. Lime gives it back after a click on the content of the window, and only then.
		if (__webView != null) @:privateAccess __webView.__backend.onWindowMouseDown(0, 0, MouseButton.LEFT);
		#end
	}

	#if (lime >= "8.4.0")
	@:noCompletion private function __abort():Void
	{
		if (__isLoading) __abortedLoads++;
		__isLoading = false;
	}

	@:noCompletion private function __createWebView():Void
	{
		if (__webView != null) return;

		// A page loads before it has a stage, too
		var stage = __stage != null ? __stage : Lib.current.stage;

		__webView = new WebView(stage != null ? stage.window : null, {autoplay: !__mediaPlaybackRequiresUserAction, hidden: true});
		__webView.onClose.add(__webView_onClose);
		__webView.onError.add(__webView_onError);
		__webView.onFocusIn.add(__webView_onFocusIn);
		__webView.onFocusOut.add(__webView_onFocusOut);
		__webView.onLoad.add(__webView_onLoad);
		__webView.onNavigate.add(__webView_onNavigate);
		__webView.onURLChange.add(__webView_onURLChange);

		__updateWebView();
	}

	@:noCompletion private function __load(url:String):Void
	{
		__createWebView();
		__abort();
		__isLoading = true;
		__isRestoring = false;

		if (__html != null)
		{
			__webView.loadHTML(__html);
		}
		else
		{
			__requests.push(url);
			__webView.load(url);
		}

		// The view says so later. AIR does before the call returns.
		__setLocation(url);
	}

	@:noCompletion private function __resolve(url:String):String
	{
		#if html5
		try
		{
			return new js.html.URL(url, js.Browser.document.baseURI).href;
		}
		catch (error:Dynamic)
		{
			return url;
		}
		#else
		#if sys
		if (~/^([a-z]:)?[\/\\]/i.match(url)) return new File(url).url;
		#end
		return ~/^[a-z][a-z0-9+.-]*:/i.match(url) ? url : "app:/" + url;
		#end
	}

	@:noCompletion private function __setLocation(url:String):Void
	{
		if (url != __location)
		{
			__location = url;
			dispatchEvent(new LocationChangeEvent(LocationChangeEvent.LOCATION_CHANGE, false, false, url));
		}
	}

	@:noCompletion private function __updateWebView():Void
	{
		if (__webView == null) return;

		if (__stage != null && __viewPort != null && __viewPort.width > 0 && __viewPort.height > 0)
		{
			// The stage may be scaled to fit its window, whose coordinates are not pixels either
			var matrix = __stage.__displayMatrix;
			var scale = __stage.window.scale;
			var x = Math.round(matrix.__transformX(__viewPort.x, __viewPort.y) / scale);
			var y = Math.round(matrix.__transformY(__viewPort.x, __viewPort.y) / scale);
			var width = Math.round(matrix.__transformX(__viewPort.right, __viewPort.bottom) / scale) - x;
			var height = Math.round(matrix.__transformY(__viewPort.right, __viewPort.bottom) / scale) - y;

			if (__webView.x != x || __webView.y != y) __webView.move(x, y);
			if (__webView.width != width || __webView.height != height) __webView.resize(width, height);
			if (!__webView.visible) __webView.visible = true;
		}
		else if (__webView.visible)
		{
			__webView.visible = false;
		}
	}
	#end

	// Event Handlers
	@:noCompletion private function __stage_onEnterFrame(event:Event):Void
	{
		if (__isFocusLost && __focused == this) __loseFocus();

		// Nothing says when the window, or the scale mode, changed where the view port is
		#if (lime >= "8.4.0")
		__updateWebView();
		#end
	}

	@:noCompletion private function __stage_onFocusIn(event:FocusEvent):Void
	{
		if (__focused == this)
		{
			__loseFocus();
			__releaseFocus();
		}
	}

	#if (lime >= "8.4.0")
	@:noCompletion private function __webView_onClose():Void
	{
		__webView = null;
	}

	@:noCompletion private function __webView_onError(message:String):Void
	{
		// WebView2 calls it an error, of this number, when a load ends because the application asked for something else
		if (__abortedLoads > 0 && message == "Navigation failed: 9")
		{
			__abortedLoads--;
			return;
		}

		// WebView2 tries a page that failed again by itself
		if (__hasFailed && !__isLoading) return;

		__hasFailed = true;
		if (__endLoad()) dispatchEvent(new ErrorEvent(ErrorEvent.ERROR, false, false, "Load error.", 3228));
	}

	@:noCompletion private function __webView_onFocusIn():Void
	{
		__isFocusLost = false;
		if (__focused != this && __stage != null) __takeFocus();
	}

	@:noCompletion private function __webView_onFocusOut():Void
	{
		// It loses the focus for a moment when the focus moves within the page
		__isFocusLost = true;
	}

	@:noCompletion private function __webView_onLoad():Void
	{
		__hasFailed = false;
		if (__endLoad()) dispatchEvent(new Event(Event.COMPLETE));
	}

	@:noCompletion private function __webView_onNavigate(url:String):Void
	{
		// AIR asks about what the page does, and not about what the application asked for
		for (i in 0...__requests.length)
		{
			var request = __requests[i];

			if (request == null || request == url || request + "/" == url)
			{
				__requests.splice(0, i + 1);
				return;
			}
		}

		if (__hasFailed && url == __location) return;

		// Lime asks about a string too when another one follows it, by the URL that WebView2 makes of it
		if (__html != null && __isLoading && StringTools.startsWith(url, "data:")) return;

		var event = new LocationChangeEvent(LocationChangeEvent.LOCATION_CHANGING, false, true, url);
		dispatchEvent(event);

		if (event.isDefaultPrevented())
		{
			__webView.onNavigate.cancel();
		}
	}

	@:noCompletion private function __webView_onURLChange(url:String):Void
	{
		// WebView2 has no URL for the page of a data: URL
		if (url == null || url == "") return;

		if (url != BLANK) __html = null;
		// Going back within a page is over without the view asking
		__requests.remove(null);

		if (url == __location + "/")
		{
			__location = url;
		}
		else
		{
			__setLocation(url);
		}
	}

	@:noCompletion private function __endLoad():Bool
	{
		var isNews = !__isRestoring;
		__abortedLoads = 0;
		__isLoading = false;
		__isRestoring = false;
		__requests = [];
		return isNews;
	}
	#end

	// Get & Set Methods
	@:noCompletion private static function get_isSupported():Bool
	{
		#if (lime >= "8.4.0")
		return WebView.isSupported;
		#else
		return false;
		#end
	}

	@:noCompletion private function get_isHistoryBackEnabled():Bool
	{
		if (!__check()) return false;

		#if (lime >= "8.4.0")
		return __webView != null && __webView.canGoBack;
		#else
		return false;
		#end
	}

	@:noCompletion private function get_isHistoryForwardEnabled():Bool
	{
		if (!__check()) return false;

		#if (lime >= "8.4.0")
		return __webView != null && __webView.canGoForward;
		#else
		return false;
		#end
	}

	@:noCompletion private function get_location():String
	{
		__check();
		return __location;
	}

	@:noCompletion private function get_mediaPlaybackRequiresUserAction():Bool
	{
		if (!__check()) __throwInvalid();
		return __mediaPlaybackRequiresUserAction;
	}

	@:noCompletion private function set_mediaPlaybackRequiresUserAction(value:Bool):Bool
	{
		if (!__check()) __throwInvalid();
		#if (android || ios || linux || mac)
		__mediaPlaybackRequiresUserAction = value;
		#end
		return value;
	}

	@:noCompletion private function get_stage():Stage
	{
		__check();
		return __stage;
	}

	@:noCompletion private function set_stage(value:Stage):Stage
	{
		if (!__check() || value == __stage) return value;

		__leaveStage();
		__stage = value;

		if (value != null)
		{
			value.addEventListener(Event.ENTER_FRAME, __stage_onEnterFrame);
			value.addEventListener(FocusEvent.FOCUS_IN, __stage_onFocusIn, true);
		}

		#if (lime >= "8.4.0")
		var previous:WebView = null;

		if (value != null && __webView != null && __webView.window != value.window)
		{
			// A view stays in the window it was made in
			previous = __webView;
			previous.onClose.remove(__webView_onClose);
			__webView = null;
		}

		if (value != null && __webView == null && (__html != null || __location != BLANK))
		{
			var wasLoading = __isLoading;
			__load(__location);
			__isRestoring = !wasLoading;
		}

		// Not before there is another one: WebView2 ends with its last view, and takes seconds to start again
		if (previous != null) previous.close();

		__updateWebView();
		#end
		return value;
	}

	@:noCompletion private function get_title():String
	{
		if (!__check()) return null;

		#if (lime >= "8.4.0")
		var title = __webView != null ? __webView.title : null;
		// Some web views name a page without a title after its URL
		return title != null && title != BLANK && title != __location ? title : "";
		#else
		return "";
		#end
	}

	@:noCompletion private function get_viewPort():Rectangle
	{
		__check();
		return __viewPort != null ? __viewPort.clone() : null;
	}

	@:noCompletion private function set_viewPort(value:Rectangle):Rectangle
	{
		if (!__check()) return value;

		__viewPort = value != null ? __roundViewPort(value) : null;

		#if (lime >= "8.4.0")
		__updateWebView();
		#end
		return value;
	}
}
#else
#if air
typedef StageWebView = flash.media.StageWebView;
#end
#end
