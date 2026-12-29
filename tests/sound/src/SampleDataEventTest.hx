package;

import openfl.events.SampleDataEvent;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Test;

class SampleDataEventTest extends Test
{
	public function test_new_()
	{
		// what a Sound gives its listeners has data, an event that a program makes has none
		var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA);
		Assert.equals(0.0, event.position);
		Assert.isNull(event.data);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.equals('[SampleDataEvent type="sampleData" bubbles=false cancelable=false eventPhase=2 position=0 data=null]', event.toString());

		var data = new ByteArray();
		event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA, true, true, 2.5, data);
		Assert.equals(2.5, event.position);
		Assert.isTrue(event.data == data);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
	}

	public function test_clone()
	{
		var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA, false, true, 3);
		var copy = event.clone();
		Assert.isNull(copy.data);
		Assert.equals(3.0, copy.position);
		Assert.isTrue(copy.cancelable);

		var data = new ByteArray();
		event.data = data;
		event.position = 4;
		copy = event.clone();
		Assert.isTrue(copy.data == data);
		Assert.equals(4.0, copy.position);
		event.data = null;
		Assert.isNull(event.data);
	}
}
