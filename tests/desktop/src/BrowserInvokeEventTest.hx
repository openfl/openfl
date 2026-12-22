package;

import openfl.events.BrowserInvokeEvent;
import utest.Assert;
import utest.Test;

class BrowserInvokeEventTest extends Test
{
	public function test_values():Void
	{
		var values:Array<Dynamic> = ["a", 1];
		var event = new BrowserInvokeEvent("test", true, true, values, "remote", "www.example.com", true, false);
		Assert.equals("test", event.type);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals(values, event.arguments);
		Assert.equals("remote", event.sandboxType);
		Assert.equals("www.example.com", event.securityDomain);
		Assert.isTrue(event.isHTTPS);
		Assert.isFalse(event.isUserEvent);
		Assert.isTrue(new BrowserInvokeEvent("test", false, false, values, null, null, false, true).isUserEvent);
		Assert.equals("browserInvoke", Std.string(BrowserInvokeEvent.BROWSER_INVOKE));
	}

	public function test_nulls():Void
	{
		// AIR 32 keeps them
		var event = new BrowserInvokeEvent("test", false, false, null, null, null, false, false);
		Assert.isNull(event.arguments);
		Assert.isNull(event.sandboxType);
		Assert.isNull(event.securityDomain);
	}

	public function test_clone():Void
	{
		var values:Array<Dynamic> = ["a"];
		var event = new BrowserInvokeEvent("test", true, false, values, "remote", "www.example.com", true, false);
		var clone:BrowserInvokeEvent = cast event.clone();
		Assert.equals("test", clone.type);
		Assert.isTrue(clone.bubbles);
		Assert.isFalse(clone.cancelable);
		Assert.equals(values, clone.arguments);
		Assert.equals("remote", clone.sandboxType);
		Assert.equals("www.example.com", clone.securityDomain);
		Assert.isTrue(clone.isHTTPS);
		Assert.isFalse(clone.isUserEvent);
	}

	public function test_toString():Void
	{
		// AIR 32 names only what every event has, with the eventPhase that OpenFL leaves out of every toString()
		var text = new BrowserInvokeEvent("test", true, false, [], "remote", "www.example.com", true, false).toString();
		Assert.equals('[Event type="test" bubbles=true cancelable=false', text.substr(0, 48));
		Assert.equals(-1, text.indexOf("example"));
	}
}
