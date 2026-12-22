package;

import openfl.events.SyncEvent;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
class SyncEventTest extends Test
{
	public function test_constants()
	{
		Assert.equals("sync", (SyncEvent.SYNC : String));
	}

	public function test_new_()
	{
		var event = new SyncEvent(SyncEvent.SYNC);
		Assert.equals("sync", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.changeList);

		var list:Array<Dynamic> = [{name: "a", code: "change"}];
		event = new SyncEvent(SyncEvent.SYNC, true, true, list);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.isTrue(event.changeList == list);
	}

	public function test_changeList()
	{
		var event = new SyncEvent(SyncEvent.SYNC, false, false, []);
		event.changeList = null;
		Assert.isNull(event.changeList);
	}

	public function test_clone()
	{
		var list:Array<Dynamic> = [{name: "a", code: "change"}];
		var event = new SyncEvent(SyncEvent.SYNC, true, true, list);
		var clone = event.clone();
		Assert.isOfType(clone, SyncEvent);
		Assert.isFalse(clone == event);
		Assert.equals("sync", clone.type);
		Assert.isTrue(clone.bubbles);
		Assert.isTrue(clone.cancelable);
		// the list itself, not a copy of it
		Assert.isTrue(cast(clone, SyncEvent).changeList == list);
	}

	public function test_toString()
	{
		Assert.equals('[SyncEvent type="sync" bubbles=false cancelable=false eventPhase=2 changeList=null]', new SyncEvent(SyncEvent.SYNC).toString());
	}
}
