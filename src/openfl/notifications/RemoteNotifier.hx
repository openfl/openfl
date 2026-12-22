package openfl.notifications;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
import openfl.events.EventDispatcher;
import openfl.Vector;

/**
	The RemoteNotifier class subscribes an application on iOS to remote
	notifications, those that a server sends through Apple.

	_OpenFL target support:_ Not supported, except when targeting AIR on iOS. As in
	AIR on a desktop, `RemoteNotifier.supportedNotificationStyles` is empty, and
	subscribing does nothing.

	@event notification Dispatched when a notification arrives while the application
						runs.
	@event status       Dispatched when the application could not be subscribed.
	@event token        Dispatched when the application is subscribed, with the token
						that the server needs.
	@see `openfl.events.RemoteNotificationEvent`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class RemoteNotifier extends EventDispatcher
{
	/**
		The ways in which the system can show notifications: constants of the
		NotificationStyle class. Where remote notifications are not supported, this is
		empty.
	**/
	public static var supportedNotificationStyles(get, never):Vector<NotificationStyle>;

	/**
		Creates a new RemoteNotifier object.
	**/
	public function new()
	{
		super();
	}

	/**
		Subscribes the application to remote notifications. Where they are not
		supported, nothing happens.

		@param options How the notifications are to be shown, or `null` for all the
					   ways the system has.
	**/
	public function subscribe(options:RemoteNotifierSubscribeOptions = null):Void {}

	/**
		Ends the subscription. Where remote notifications are not supported, nothing
		happens.
	**/
	public function unsubscribe():Void {}

	// Get & Set Methods
	@:noCompletion private static function get_supportedNotificationStyles():Vector<NotificationStyle>
	{
		return new Vector<NotificationStyle>();
	}
}
#else
#if air
typedef RemoteNotifier = flash.notifications.RemoteNotifier;
#end
#end
