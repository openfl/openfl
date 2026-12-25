package openfl.events;

#if !flash
import openfl.text.ime.IIMEClient;

/**
	An IMEEvent object is dispatched while a user enters text with an input
	method editor (IME), with which more characters can be entered than the
	keyboard has keys, such as those of Chinese, Japanese and Korean.

	@see `openfl.system.IME`
	@see `openfl.system.System.ime`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class IMEEvent extends TextEvent
{
	/**
		Defines the value of the `type` property of an `imeComposition` event
		object, dispatched when the user has finished a composition.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `target` | The IME object, which `System.ime` gives. |
		| `text` | The text of the composition. In Flash Player and AIR, it is as the user typed it, before other characters were picked for it. Elsewhere, the system gives only the text that is entered. |
	**/
	public static inline var IME_COMPOSITION:EventType<IMEEvent> = "imeComposition";

	/**
		Defines the value of the `type` property of an `imeStartComposition` event
		object, dispatched when the user starts a composition. To show the
		composition in its own text, a listener sets the `imeClient` property.
		If none does, the text comes in a `textInput` event once the user has
		finished.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `target` | The InteractiveObject that has the focus. |
	**/
	public static inline var IME_START_COMPOSITION:EventType<IMEEvent> = "imeStartComposition";

	/**
		The object that shows the composition in its own text. A listener of the
		`imeStartComposition` event sets it.
	**/
	public var imeClient:IIMEClient;

	/**
		Creates an Event object that contains information about IME events.
		Event objects are passed as parameters to event listeners.

		@param type       The type of the event, `IMEEvent.IME_COMPOSITION` or
						  `IMEEvent.IME_START_COMPOSITION`.
		@param bubbles    Determines whether the Event object participates in
						  the bubbling stage of the event flow.
		@param cancelable Determines whether the Event object can be canceled.
		@param text       The text of the composition.
		@param imeClient  The object that shows the composition in its own text.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, text:String = "", imeClient:IIMEClient = null)
	{
		super(type, bubbles, cancelable, text);

		this.imeClient = imeClient;
	}

	public override function clone():IMEEvent
	{
		var event = new IMEEvent(type, bubbles, cancelable);
		// Given to the constructor, null would become the default
		event.text = text;
		event.imeClient = imeClient;
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("IMEEvent", ["type", "bubbles", "cancelable", "eventPhase", "text", "imeClient"]);
	}

	@:noCompletion private override function __init():Void
	{
		super.__init();
		imeClient = null;
	}
}
#else
typedef IMEEvent = flash.events.IMEEvent;
#end
