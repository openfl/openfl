package openfl.events;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.errors.TypeError;

/**
	An HTMLLoader object dispatches an HTMLUncaughtScriptExceptionEvent object
	when a script in its page throws something that nothing catches.

	Call `preventDefault()` to keep it from being traced.

	_OpenFL target support:_ OpenFL has no HTMLLoader that shows a page, so
	nothing dispatches this event.

	@see `openfl.html.HTMLLoader`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class HTMLUncaughtScriptExceptionEvent extends Event
{
	/**
		The `HTMLUncaughtScriptExceptionEvent.UNCAUGHT_SCRIPT_EXCEPTION` constant
		defines the value of the `type` property of an
		`uncaughtScriptException` event object.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `true` |
		| `exceptionValue` | What was thrown. |
		| `stackTrace` | Where it was thrown. |
		| `target` | The HTMLLoader object. |
	**/
	public static inline var UNCAUGHT_SCRIPT_EXCEPTION:EventType<HTMLUncaughtScriptExceptionEvent> = "uncaughtScriptException";

	/**
		What was thrown. A script can throw any value, and most throw an `Error`
		object.
	**/
	public var exceptionValue:Dynamic;

	/**
		The functions that were running when it was thrown, the innermost one
		first, or `null` if what was thrown does not say. Each has the URL of
		the script, the line in it, and the name of the function.
	**/
	public var stackTrace:Array<{sourceURL:String, line:Float, functionName:String}>;

	/**
		Creates an HTMLUncaughtScriptExceptionEvent object.

		@param exceptionValue What was thrown. `stackTrace` is a copy of its
							  `stackTrace`, if it has one.
		@throws TypeError `exceptionValue` is `null`, or its `stackTrace` is not
						  an array.
	**/
	public function new(exceptionValue:Dynamic)
	{
		super(UNCAUGHT_SCRIPT_EXCEPTION, false, true);

		if (exceptionValue == null)
		{
			throw new TypeError("Error #1009: Cannot access a property or method of a null object reference.", 1009);
		}

		this.exceptionValue = exceptionValue;

		// A script can throw a string or a number as well
		if (!Reflect.isObject(exceptionValue) || (exceptionValue is String)) return;

		var value:Dynamic = Reflect.getProperty(exceptionValue, "stackTrace");

		if (value != null)
		{
			if (!(value is Array))
			{
				throw new TypeError("Error #1034: Type Coercion failed: cannot convert " + value + " to Array.", 1034);
			}

			var functions:Array<{sourceURL:String, line:Float, functionName:String}> = value;
			stackTrace = functions.copy();
		}
	}

	public override function clone():HTMLUncaughtScriptExceptionEvent
	{
		var event = new HTMLUncaughtScriptExceptionEvent(exceptionValue);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}
}
#else
#if air
typedef HTMLUncaughtScriptExceptionEvent = flash.events.HTMLUncaughtScriptExceptionEvent;
#end
#end
