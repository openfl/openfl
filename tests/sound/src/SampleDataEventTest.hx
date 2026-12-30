package;

import openfl.events.SampleDataEvent;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import utest.Assert;
import utest.Test;

class SampleDataEventTest extends Test
{
	@Ignored
	public function test_data()
	{
		// TODO:  Confirm functionality

		var sampleDataEvent = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA);
		var exists = sampleDataEvent.data;

		// revisit this, perhaps the event should have a null ByteArray, should be populated when dispatched?

		// Assert.notNull (exists);
	}

	public function test_position()
	{
		// TODO: Confirm functionality

		var sampleDataEvent = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA);
		var exists = sampleDataEvent.position;

		Assert.notNull(exists);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var sampleDataEvent = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA);
		Assert.notNull(sampleDataEvent);
	}

	public function test_positionAndDataGiven()
	{
		var bytes = new ByteArray();
		var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA, false, false, 5, bytes);
		Assert.equals(5, event.position);
		Assert.isTrue(event.data == bytes);

		var copy:SampleDataEvent = cast event.clone();
		Assert.equals(5, copy.position);
		Assert.isTrue(copy.data == bytes);
	}

	#if !flash
	public function test_dataLeftOutIsReadyToBeFilled()
	{
		var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA);
		Assert.equals(0, event.position);
		Assert.equals(0, event.data.length);
		Assert.isTrue(event.data.endian == Endian.LITTLE_ENDIAN);
	}
	#end
}
