package;

import openfl.events.NetDataEvent;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
class NetDataEventTest extends Test
{
	public function test_constants()
	{
		Assert.equals("mediaTypeData", (NetDataEvent.MEDIA_TYPE_DATA : String));
	}

	public function test_new_()
	{
		var event = new NetDataEvent(NetDataEvent.MEDIA_TYPE_DATA);
		Assert.equals("mediaTypeData", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.equals(0.0, event.timestamp);
		Assert.isNull(event.info);

		var info:Dynamic = {handler: "onMetaData", args: [1]};
		event = new NetDataEvent(NetDataEvent.MEDIA_TYPE_DATA, true, true, 12.5, info);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals(12.5, event.timestamp);
		Assert.isTrue(event.info == info);
	}

	public function test_clone()
	{
		var info:Dynamic = {handler: "onMetaData", args: [1]};
		var event = new NetDataEvent(NetDataEvent.MEDIA_TYPE_DATA, true, true, 12.5, info);
		var clone:NetDataEvent = cast event.clone();
		Assert.isOfType(clone, NetDataEvent);
		Assert.isFalse(clone == event);
		Assert.isTrue(clone.info == info);
		Assert.equals(event.toString(), clone.toString());
	}

	public function test_toString()
	{
		// info is not in it
		Assert.equals('[NetDataEvent type="mediaTypeData" bubbles=true cancelable=true eventPhase=2 timestamp=12.5]',
			new NetDataEvent(NetDataEvent.MEDIA_TYPE_DATA, true, true, 12.5, {handler: "onMetaData"}).toString());
	}
}
