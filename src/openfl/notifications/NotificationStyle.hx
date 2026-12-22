package openfl.notifications;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
/**
	The NotificationStyle class holds the ways in which a mobile system can show
	the user a remote notification.

	@see `openfl.notifications.RemoteNotifierSubscribeOptions.notificationStyles`
**/
@SuppressWarnings("checkstyle:FieldDocComment")
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract NotificationStyle(String) from String to String
{
	/**
		The notification is shown as a message.
	**/
	public var ALERT = "alert";

	/**
		The notification puts a number on the icon of the application.
	**/
	public var BADGE = "badge";

	/**
		The notification plays a sound.
	**/
	public var SOUND = "sound";
}
#else
#if air
typedef NotificationStyle = flash.notifications.NotificationStyle;
#end
#end
