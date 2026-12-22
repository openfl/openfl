package;

import openfl.events.RemoteNotificationEvent;
import openfl.notifications.NotificationStyle;
import openfl.notifications.RemoteNotifier;
import openfl.notifications.RemoteNotifierSubscribeOptions;
import openfl.Vector;
import utest.Assert;
import utest.Test;

/**
	What is expected is what AIR 32 does on a desktop, where there are no remote notifications.
**/
class RemoteNotifierTest extends Test
{
	private function names(styles:Vector<NotificationStyle>):Array<String>
	{
		return [for (style in styles) Std.string(style)];
	}

	public function test_supportedNotificationStyles():Void
	{
		var styles = RemoteNotifier.supportedNotificationStyles;
		Assert.equals(0, styles.length);
		Assert.isFalse(styles.fixed);
		Assert.notEquals(styles, RemoteNotifier.supportedNotificationStyles);
	}

	public function test_subscribe():Void
	{
		var notifier = new RemoteNotifier();
		var events = 0;
		for (type in ["token", "notification", "status"]) notifier.addEventListener(type, function(_) events++);
		notifier.subscribe();
		notifier.subscribe(new RemoteNotifierSubscribeOptions());
		notifier.unsubscribe();
		Assert.equals(0, events);
	}

	public function test_notificationStyles():Void
	{
		var options = new RemoteNotifierSubscribeOptions();
		Assert.same([], names(options.notificationStyles));
		Assert.isFalse(options.notificationStyles.fixed);
		options.notificationStyles.push(NotificationStyle.ALERT);
		Assert.same(["alert"], names(options.notificationStyles));

		var styles = new Vector<NotificationStyle>();
		styles.push(NotificationStyle.SOUND);
		styles.push(NotificationStyle.ALERT);
		styles.push(null);
		styles.push(NotificationStyle.SOUND);
		styles.push(NotificationStyle.BADGE);
		options.notificationStyles = styles;
		Assert.same(["sound", "alert", "sound", "badge"], names(options.notificationStyles));
		styles.push(NotificationStyle.ALERT);
		Assert.equals(4, options.notificationStyles.length);

		options.notificationStyles = null;
		Assert.same([], names(options.notificationStyles));
	}

	#if !flash
	public function test_notificationStylesLeavesOutOthers():Void
	{
		var options = new RemoteNotifierSubscribeOptions();
		var styles = new Vector<NotificationStyle>();
		styles.push("Alert");
		styles.push("zz");
		styles.push("badge");
		options.notificationStyles = styles;
		Assert.same(["badge"], names(options.notificationStyles));
	}
	#end

	public function test_event():Void
	{
		var event = new RemoteNotificationEvent(RemoteNotificationEvent.TOKEN);
		Assert.equals("token", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.data);
		Assert.isNull(event.tokenId);
		Assert.equals("notification", Std.string(RemoteNotificationEvent.NOTIFICATION));

		var data = {a: 1};
		event = new RemoteNotificationEvent("test", true, true, data, "token 1");
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals(data, event.data);
		Assert.equals("token 1", event.tokenId);
		// Only what every event has, with the eventPhase that OpenFL leaves out of every toString()
		Assert.equals('[Event type="test" bubbles=true cancelable=true', event.toString().substr(0, 47));

		var clone = event.clone();
		Assert.equals("test", clone.type);
		Assert.isTrue(clone.bubbles);
		Assert.isTrue(clone.cancelable);
		#if !flash
		// AIR's clone is a plain Event, without the data, which is a fault
		var clone:RemoteNotificationEvent = cast clone;
		Assert.equals(data, clone.data);
		Assert.equals("token 1", clone.tokenId);
		#end
	}

	public function test_constants():Void
	{
		Assert.equals("alert", Std.string(NotificationStyle.ALERT));
		Assert.equals("badge", Std.string(NotificationStyle.BADGE));
		Assert.equals("sound", Std.string(NotificationStyle.SOUND));
	}
}
