package;

import openfl.events.NetFilterEvent;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
class NetFilterEventTest extends Test
{
	private function bytes(text:String):ByteArray
	{
		var result = new ByteArray();
		result.writeUTFBytes(text);
		return result;
	}

	public function test_new_()
	{
		var event = new NetFilterEvent("filter");
		Assert.equals("filter", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.header);
		Assert.isNull(event.data);

		var header = bytes("head");
		var data = bytes("data");
		event = new NetFilterEvent("filter", true, true, header, data);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.isTrue(event.header == header);
		Assert.isTrue(event.data == data);
	}

	public function test_clone()
	{
		var event = new NetFilterEvent("filter", true, true, bytes("head"), bytes("data"));
		var clone:NetFilterEvent = cast event.clone();
		Assert.isOfType(clone, NetFilterEvent);
		Assert.isFalse(clone == event);
		// the same ByteArrays, not copies of them
		Assert.isTrue(clone.header == event.header);
		Assert.isTrue(clone.data == event.data);
		Assert.equals(event.toString(), clone.toString());
	}

	public function test_toString()
	{
		Assert.equals('[NetTransformEvent type="filter" bubbles=false cancelable=false eventPhase=2 header=null data=null]',
			new NetFilterEvent("filter").toString());
		var event = new NetFilterEvent("filter", true, true, bytes("head"), bytes("data"));
		Assert.equals('[NetTransformEvent type="filter" bubbles=true cancelable=true eventPhase=2 header=head data=data]', event.toString());
	}
}
