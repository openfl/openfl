package openfl.events;

#if !flash
import openfl.display.BitmapData;
import openfl.utils.ByteArray;
import openfl.Vector;

/**
	A ShaderJob object dispatches a ShaderEvent object when a shader operation
	that runs in the background finishes. There is only one type of shader
	event: `ShaderEvent.COMPLETE`.

	@see `openfl.display.ShaderJob`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class ShaderEvent extends Event
{
	/**
		The `ShaderEvent.COMPLETE` constant defines the value of the `type`
		property of a `complete` event object.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `bitmapData` | The result, if the job's target is a BitmapData object. |
		| `byteArray` | The result, if the job's target is a ByteArray object. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `target` | The ShaderJob object that finished. |
		| `vector` | The result, if the job's target is a Vector of numbers. |
	**/
	public static inline var COMPLETE:EventType<ShaderEvent> = "complete";

	/**
		The BitmapData object that was given as the `target` of the ShaderJob
		object, or `null` if its target is of another type.
	**/
	public var bitmapData:BitmapData;

	/**
		The ByteArray object that was given as the `target` of the ShaderJob
		object, or `null` if its target is of another type.
	**/
	public var byteArray:ByteArray;

	/**
		The Vector object that was given as the `target` of the ShaderJob
		object, or `null` if its target is of another type.
	**/
	public var vector:Vector<Float>;

	/**
		Creates an Event object that contains information about shader events.
		Event objects are passed as parameters to event listeners.

		@param type       The type of the event. There is only one type of
						  shader event: `ShaderEvent.COMPLETE`.
		@param bubbles    Determines whether the Event object participates in
						  the bubbling stage of the event flow.
		@param cancelable Determines whether the Event object can be canceled.
		@param bitmapData The BitmapData object with the shader's result.
		@param byteArray  The ByteArray object with the shader's result.
		@param vector     The Vector object with the shader's result.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, bitmapData:BitmapData = null, byteArray:ByteArray = null,
			vector:Vector<Float> = null)
	{
		super(type, bubbles, cancelable);

		this.bitmapData = bitmapData;
		this.byteArray = byteArray;
		this.vector = vector;
	}

	public override function clone():ShaderEvent
	{
		var event = new ShaderEvent(type, bubbles, cancelable, bitmapData, byteArray, vector);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("ShaderEvent", ["type", "bubbles", "cancelable", "eventPhase", "bitmapData", "byteArray", "vector"]);
	}
}
#else
typedef ShaderEvent = flash.events.ShaderEvent;
#end
