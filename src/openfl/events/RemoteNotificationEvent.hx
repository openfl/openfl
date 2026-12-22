package openfl.events;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
/**
	A RemoteNotifier object dispatches a RemoteNotificationEvent object when the
	application is subscribed to remote notifications, and when one arrives.

	_OpenFL target support:_ Not supported, except when targeting AIR on iOS.
	Elsewhere the events are never dispatched.

	@see `openfl.notifications.RemoteNotifier`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class RemoteNotificationEvent extends Event
{
	/**
		The `RemoteNotificationEvent.NOTIFICATION` constant defines the value of the
		`type` property of the event object as a notification arrives.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `data` | What the notification holds. |
		| `target` | The RemoteNotifier object. |
	**/
	public static inline var NOTIFICATION:EventType<RemoteNotificationEvent> = "notification";

	/**
		The `RemoteNotificationEvent.TOKEN` constant defines the value of the `type`
		property of the event object as the application is subscribed.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The RemoteNotifier object. |
		| `tokenId` | The token that the server needs to send notifications. |
	**/
	public static inline var TOKEN:EventType<RemoteNotificationEvent> = "token";

	/**
		What the notification holds, an object with the names the server used.
	**/
	public var data(default, null):Dynamic;

	/**
		The token that the server needs to send notifications to this application.
	**/
	public var tokenId(default, null):String;

	/**
		Creates a RemoteNotificationEvent object.

		@param type       The type of the event.
		@param bubbles    Whether the event bubbles.
		@param cancelable Whether the event can be canceled.
		@param data       What the notification holds.
		@param tokenId    The token of the subscription.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, data:Dynamic = null, tokenId:String = null)
	{
		super(type, bubbles, cancelable);

		this.data = data;
		this.tokenId = tokenId;
	}

	public override function clone():RemoteNotificationEvent
	{
		var event = new RemoteNotificationEvent(type, bubbles, cancelable, data, tokenId);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}
}
#else
#if air
typedef RemoteNotificationEvent = flash.events.RemoteNotificationEvent;
#end
#end
