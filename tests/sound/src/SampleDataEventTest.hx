package;

import openfl.events.SampleDataEvent;
import openfl.media.Sound;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import utest.Assert;
import utest.Test;

class SampleDataEventTest extends Test
{
	public function test_new_()
	{
		var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA);
		Assert.equals(0.0, event.position);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		#if flash
		Assert.isNull(event.data);
		Assert.equals('[SampleDataEvent type="sampleData" bubbles=false cancelable=false eventPhase=2 position=0 data=null]', event.toString());
		#else
		// Flash gives an event that a program makes no data. A program that ran with 9.6 may write to what it had there.
		Assert.notNull(event.data);
		Assert.equals(0, event.data.length);
		Assert.equals(Endian.LITTLE_ENDIAN, event.data.endian);
		Assert.isFalse(event.data == new SampleDataEvent(SampleDataEvent.SAMPLE_DATA).data);
		Assert.equals('[SampleDataEvent type="sampleData" bubbles=false cancelable=false eventPhase=2 position=0 data=]', event.toString());
		#end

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
		Assert.isTrue(copy.data == event.data);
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
		Assert.isNull(event.clone().data);
	}

	#if !flash
	public function test_dispatchedByProgram()
	{
		// As a program for 9.6 gets the samples of a generated sound, to write them to a file
		var sound = new Sound();
		sound.addEventListener(SampleDataEvent.SAMPLE_DATA, function(event:SampleDataEvent)
		{
			event.data.writeFloat(0.5);
			event.data.writeFloat(-0.25);
		});
		var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA);
		sound.dispatchEvent(event);
		Assert.equals(8, event.data.length);
		event.data.position = 0;
		Assert.equals(0.5, event.data.readFloat());
		Assert.equals(-0.25, event.data.readFloat());
	}
	#end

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
