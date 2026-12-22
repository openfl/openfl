package openfl.events;

#if !flash
import openfl.media.AudioOutputChangeReason;

/**
	The AudioDeviceManager object dispatches an AudioOutputChangeEvent object
	when the devices that can play sound change, or when sound moves to
	another one. There is one type of this event:
	`AudioOutputChangeEvent.AUDIO_OUTPUT_CHANGE`.

	@see `openfl.media.AudioDeviceManager`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class AudioOutputChangeEvent extends Event
{
	/**
		The `AudioOutputChangeEvent.AUDIO_OUTPUT_CHANGE` constant defines the
		value of the `type` property of an `audioOutputChange` event object.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `reason` | Why the output changed. |
		| `target` | The AudioDeviceManager object. |
	**/
	public static inline var AUDIO_OUTPUT_CHANGE:EventType<AudioOutputChangeEvent> = "audioOutputChange";

	/**
		Why the output changed: one of the values of the
		AudioOutputChangeReason class.
	**/
	public var reason(default, null):AudioOutputChangeReason;

	/**
		Creates an Event object that tells of a change of the audio output.

		@param type       The type of the event. There is only one type:
						  `AudioOutputChangeEvent.AUDIO_OUTPUT_CHANGE`.
		@param bubbles    Determines whether the Event object participates in
						  the bubbling stage of the event flow.
		@param cancelable Determines whether the Event object can be canceled.
		@param reason     Why the output changed.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, reason:AudioOutputChangeReason = null)
	{
		super(type, bubbles, cancelable);

		this.reason = reason;
	}

	public override function clone():AudioOutputChangeEvent
	{
		var event = new AudioOutputChangeEvent(type, bubbles, cancelable, reason);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("AudioOutputChangeEvent", ["type", "bubbles", "cancelable", "reason"]);
	}
}
#else
typedef AudioOutputChangeEvent = flash.events.AudioOutputChangeEvent;
#end
