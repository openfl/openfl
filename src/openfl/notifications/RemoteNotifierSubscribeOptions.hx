package openfl.notifications;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
import openfl.Vector;

/**
	The RemoteNotifierSubscribeOptions class holds what an application asks for as
	it subscribes to remote notifications.

	@see `openfl.notifications.RemoteNotifier.subscribe()`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class RemoteNotifierSubscribeOptions
{
	/**
		The ways in which notifications are to be shown: constants of the
		NotificationStyle class. Other values are left out.

		Assigning a Vector copies it, and assigning `null` leaves the property empty.

		@default an empty Vector
	**/
	public var notificationStyles(default, set):Vector<NotificationStyle>;

	/**
		Creates a new RemoteNotifierSubscribeOptions object.
	**/
	public function new()
	{
		notificationStyles = null;
	}

	// Get & Set Methods
	@:noCompletion private function set_notificationStyles(value:Vector<NotificationStyle>):Vector<NotificationStyle>
	{
		notificationStyles = new Vector<NotificationStyle>();

		if (value != null)
		{
			for (style in value)
			{
				if (style == ALERT || style == BADGE || style == SOUND) notificationStyles.push(style);
			}
		}

		return value;
	}
}
#else
#if air
typedef RemoteNotifierSubscribeOptions = flash.notifications.RemoteNotifierSubscribeOptions;
#end
#end
