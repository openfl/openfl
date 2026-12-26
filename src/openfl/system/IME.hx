package openfl.system;

#if !flash
import openfl.display.DisplayObject;
import openfl.display.InteractiveObject;
import openfl.display.Stage;
import openfl.errors.Error;
import openfl.errors.TypeError;
import openfl.events.EventDispatcher;
import openfl.events.IMEEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.text.ime.CompositionAttributeRange;
import openfl.text.ime.IIMEClient;
import openfl.Vector;

/**
	The IME class lets a program work with the input method editor (IME) of the
	system, with which a user enters more characters than the keyboard has keys,
	such as those of Chinese, Japanese and Korean.

	`System.ime` is the only object of this class. It dispatches an
	`imeComposition` event when the user has finished a composition. An object
	that has the focus dispatches `imeStartComposition` when one starts.

	Outside of Flash Player and AIR, this requires a native target of Lime,
	whose text input reports a composition as it changes. It does not report
	which mode the IME is in, and cannot change that or the composition. On
	HTML5, the browser shows the composition itself, `isSupported` is `false`,
	and only the text that is entered comes, in a `textInput` event.

	@event imeComposition Dispatched when the user has finished a composition.

	@see `openfl.events.IMEEvent`
	@see `openfl.system.Capabilities.hasIME`
	@see `openfl.system.System.ime`
	@see `openfl.text.ime.IIMEClient`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.DisplayObject)
@:access(openfl.display.Stage)
@:final class IME extends EventDispatcher
{
	/**
		The conversion mode of the IME, one of the IMEConversionMode constants.

		Outside of Flash Player and AIR, it is `IMEConversionMode.UNKNOWN`, and
		setting it throws an error.

		@throws Error     The mode could not be set.
		@throws TypeError The value is `null`.
	**/
	public static var conversionMode(get, set):IMEConversionMode;

	/**
		Whether the IME is on. When it is off, keys enter letters and numbers.

		Outside of Flash Player and AIR, it is `true` where `isSupported` is
		`true`, and setting it to anything else throws an error.

		@throws Error The IME could not be turned on or off.
	**/
	public static var enabled(get, set):Bool;

	/**
		Whether this class is supported on the current platform. Outside of Flash
		Player and AIR, it is `true` on native targets and `false` on HTML5.
	**/
	public static var isSupported(get, never):Bool;

	@:noCompletion private static var __client:IIMEClient;
	@:noCompletion private static var __instance:IME;
	// The stage whose window the user composes text in, or null if none
	@:noCompletion private static var __stage:Stage;
	@:noCompletion private static var __target:InteractiveObject;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(IME, {
			"conversionMode": {
				get: function()
				{
					return IME.get_conversionMode();
				},
				set: function(value)
				{
					return IME.set_conversionMode(value);
				}
			},
			"enabled": {
				get: function()
				{
					return IME.get_enabled();
				},
				set: function(value)
				{
					return IME.set_enabled(value);
				}
			},
			"isSupported": {
				get: function()
				{
					return IME.get_isSupported();
				}
			}
		});
	}
	#end

	@:noCompletion private function new()
	{
		super();
	}

	/**
		Gives up the composition in progress, if there is one, and confirms it
		with its client by calling `confirmComposition()`. Call this method when
		the user clicks outside of the composition, or when the object that has
		the focus is removed or reset.
	**/
	public static function compositionAbandoned():Void
	{
		var stage = __stage;
		if (stage == null) return;

		__endComposition(null, true);

		// The system drops a composition when text input ends
		stage.__setTextInput(false);
		stage.__setTextInput(true);
	}

	/**
		Tells the IME that the selection within the composition changed. Call this
		method when the user or the program changes it.

		Outside of Flash Player and AIR, it has no effect.

		@param start The start of the selection, counted from the start of the
					 composition.
		@param end   The end of the selection, counted from the start of the
					 composition.
	**/
	public static function compositionSelectionChanged(start:Int, end:Int):Void {}

	/**
		Has the IME pick the first candidate for the composition in progress, if
		there is one.

		@throws Error The IME could not do so. Outside of Flash Player and AIR, it
					  never can.
	**/
	public static function doConversion():Void
	{
		if (__stage != null) __throwError();
	}

	/**
		Sets the text of the composition, for which the user can then pick
		candidates. If the IME is not in use, this method has no effect.

		@param composition The text to send to the IME.
		@throws Error     The IME did not take the text. Outside of Flash Player and
						  AIR, it never does while a composition is in progress.
		@throws TypeError `composition` is `null`.
	**/
	public static function setCompositionString(composition:String):Void
	{
		if (composition == null)
		{
			throw new TypeError("Error #2007: Parameter composition must be non-null.", 2007);
		}

		if (__stage != null) __throwError();
	}

	// Ends the composition when its text is entered, before the stage dispatches textInput
	@:noCompletion private static function __commitComposition(stage:Stage, text:String):Void
	{
		if (__stage != stage) return;

		__endComposition(text, false);
		System.ime.dispatchEvent(new IMEEvent(IMEEvent.IME_COMPOSITION, false, false, text));
	}

	@:noCompletion private static function __endComposition(text:String, preserveSelection:Bool):Void
	{
		var client = __client;
		__client = null;
		__stage = null;
		__target = null;

		if (client != null) client.confirmComposition(text, preserveSelection);
	}

	// The index in a string of a number of UTF-16 units, which the system counts in
	@:noCompletion private static function __getIndex(text:String, units:Int):Int
	{
		if (units <= 0) return 0;

		#if (neko || (cpp && !haxe4))
		// The string is in UTF-8, where 4 bytes stand for a surrogate pair
		var i = 0;
		while (i < text.length && units > 0)
		{
			var code = text.charCodeAt(i);
			i += code < 0x80 ? 1 : (code < 0xE0 ? 2 : (code < 0xF0 ? 3 : 4));
			units -= code < 0xF0 ? 1 : 2;
		}
		return i;
		#else
		return units > text.length ? text.length : units;
		#end
	}

	@:noCompletion private static function __throwError():Void
	{
		throw new Error("Error #2063: Error attempting to execute IME command.", 2063);
	}

	// Called with all the text of the composition each time that it changes, and with none once it is over
	@:noCompletion private static function __updateComposition(stage:Stage, text:String, start:Int, length:Int):Void
	{
		var target:InteractiveObject = stage.focus != null ? stage.focus : stage;

		if (__stage != null && (__stage != stage || __target != target))
		{
			// The focus went to another object, for which this is a composition of its own
			__endComposition("", false);
		}

		if (text == null || text == "")
		{
			// The text that was entered has come already, or the user canceled
			if (__stage != null) __endComposition("", false);
			return;
		}

		if (__stage == null)
		{
			__stage = stage;
			__target = target;

			var event = new IMEEvent(IMEEvent.IME_START_COMPOSITION);
			var stack = new Array<DisplayObject>();
			target.__getInteractive(stack);
			stack.reverse();
			stage.__dispatchStack(event, stack);

			// A listener may have given up the composition
			if (__stage != stage) return;
			__client = event.imeClient;
		}

		if (__client == null) return;

		var end = __getIndex(text, start + length);
		start = __getIndex(text, start);

		// The clause that is being changed, and what is before and after it. Which of them are converted is not known
		var attributes = new Vector<CompositionAttributeRange>();
		if (start > 0 || end == start) attributes.push(new CompositionAttributeRange(0, end == start ? text.length : start, false, false));
		if (end > start) attributes.push(new CompositionAttributeRange(start, end, true, false));
		if (end > start && end < text.length) attributes.push(new CompositionAttributeRange(end, text.length, false, false));

		var client = __client;
		client.updateComposition(text, attributes, start, end);
		if (__client != client) return;

		// The window of the IME opens beside this area
		var bounds = client.getTextBounds(client.compositionStartIndex, client.compositionEndIndex);
		if (bounds == null) return;

		var topLeft = target.localToGlobal(bounds.topLeft);
		var bottomRight = target.localToGlobal(bounds.bottomRight);
		var area = new Rectangle(topLeft.x, topLeft.y, 0, 0);
		area.bottomRight = bottomRight;
		stage.__setTextInputArea(area);
	}

	// Get & Set Methods
	@:noCompletion private static function get_conversionMode():IMEConversionMode
	{
		return UNKNOWN;
	}

	@:noCompletion private static function set_conversionMode(value:IMEConversionMode):IMEConversionMode
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter mode must be non-null.", 2007);
		}

		__throwError();
		return value;
	}

	@:noCompletion private static function get_enabled():Bool
	{
		return isSupported;
	}

	@:noCompletion private static function set_enabled(value:Bool):Bool
	{
		if (value != isSupported) __throwError();
		return value;
	}

	@:noCompletion private static function get_isSupported():Bool
	{
		return Capabilities.hasIME;
	}
}
#else
typedef IME = flash.system.IME;
#end
