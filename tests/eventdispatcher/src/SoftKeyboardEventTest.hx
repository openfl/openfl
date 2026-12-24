package;

import openfl.display.InteractiveObject;
import openfl.display.Sprite;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.SoftKeyboardEvent;
import openfl.events.SoftKeyboardTrigger;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
class SoftKeyboardEventTest extends Test
{
	public function test_constants()
	{
		Assert.equals("softKeyboardActivate", (SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATE : String));
		Assert.equals("softKeyboardActivating", (SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATING : String));
		Assert.equals("softKeyboardDeactivate", (SoftKeyboardEvent.SOFT_KEYBOARD_DEACTIVATE : String));
		Assert.equals("contentTriggered", (SoftKeyboardTrigger.CONTENT_TRIGGERED : String));
		Assert.equals("userTriggered", (SoftKeyboardTrigger.USER_TRIGGERED : String));
	}

	public function test_new_()
	{
		var related:InteractiveObject = new Sprite();
		var event = new SoftKeyboardEvent(SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATING, true, false, related, SoftKeyboardTrigger.USER_TRIGGERED);
		Assert.equals("softKeyboardActivating", event.type);
		Assert.isTrue(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.equals(related, event.relatedObject);
		Assert.equals(SoftKeyboardTrigger.USER_TRIGGERED, event.triggerType);

		event.relatedObject = null;
		Assert.isNull(event.relatedObject);

		var plain:Event = event;
		Assert.isFalse(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (plain, ErrorEvent));
	}

	public function test_listener()
	{
		// Each of the three constants takes a listener for this event
		var types:Array<String> = [];
		var listener = function(event:SoftKeyboardEvent):Void types.push(event.type);
		var dispatcher = new EventDispatcher();
		dispatcher.addEventListener(SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATE, listener);
		dispatcher.addEventListener(SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATING, listener);
		dispatcher.addEventListener(SoftKeyboardEvent.SOFT_KEYBOARD_DEACTIVATE, listener);

		for (type in ["softKeyboardDeactivate", "softKeyboardActivating", "softKeyboardActivate"])
		{
			dispatcher.dispatchEvent(new SoftKeyboardEvent(type, false, false, null, SoftKeyboardTrigger.CONTENT_TRIGGERED));
		}

		Assert.same(["softKeyboardDeactivate", "softKeyboardActivating", "softKeyboardActivate"], types);
	}

	public function test_clone()
	{
		var related:InteractiveObject = new Sprite();
		var event = new SoftKeyboardEvent("a", true, true, related, SoftKeyboardTrigger.CONTENT_TRIGGERED).clone();
		Assert.equals("a", event.type);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals(related, event.relatedObject);
		Assert.equals(SoftKeyboardTrigger.CONTENT_TRIGGERED, event.triggerType);
	}
}
