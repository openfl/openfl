package;

import openfl.display.BitmapData;
import openfl.events.EventPhase;
import openfl.events.ShaderEvent;
import openfl.utils.ByteArray;
import openfl.Vector;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class ShaderEventTest extends Test
{
	public function test_COMPLETE()
	{
		Assert.equals("complete", ShaderEvent.COMPLETE);
	}

	public function test_new_()
	{
		var event = new ShaderEvent(ShaderEvent.COMPLETE);

		Assert.equals("complete", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.bitmapData);
		Assert.isNull(event.byteArray);
		Assert.isNull(event.vector);

		var bitmapData = new BitmapData(1, 1);
		var byteArray = new ByteArray();
		var vector = new Vector<Float>(2);
		event = new ShaderEvent("other", true, true, bitmapData, byteArray, vector);

		Assert.equals("other", event.type);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.isTrue(event.bitmapData == bitmapData);
		Assert.isTrue(event.byteArray == byteArray);
		Assert.isTrue(event.vector == vector);
	}

	public function test_properties()
	{
		var event = new ShaderEvent(ShaderEvent.COMPLETE);
		var bitmapData = new BitmapData(1, 1);
		var byteArray = new ByteArray();
		var vector = new Vector<Float>(2);

		event.bitmapData = bitmapData;
		event.byteArray = byteArray;
		event.vector = vector;

		Assert.isTrue(event.bitmapData == bitmapData);
		Assert.isTrue(event.byteArray == byteArray);
		Assert.isTrue(event.vector == vector);

		event.bitmapData = null;
		event.byteArray = null;
		event.vector = null;

		Assert.isNull(event.bitmapData);
		Assert.isNull(event.byteArray);
		Assert.isNull(event.vector);
	}

	public function test_clone()
	{
		var bitmapData = new BitmapData(1, 1);
		var byteArray = new ByteArray();
		var vector = new Vector<Float>(2);
		var event = new ShaderEvent(ShaderEvent.COMPLETE, true, true, bitmapData, byteArray, vector);
		var copy = cast(event.clone(), ShaderEvent);

		Assert.notEquals(event, copy);
		Assert.equals("complete", copy.type);
		Assert.isTrue(copy.bubbles);
		Assert.isTrue(copy.cancelable);
		Assert.isTrue(copy.bitmapData == bitmapData);
		Assert.isTrue(copy.byteArray == byteArray);
		Assert.isTrue(copy.vector == vector);
		Assert.equals(EventPhase.AT_TARGET, copy.eventPhase);
	}

	public function test_toString()
	{
		Assert.equals('[ShaderEvent type="t" bubbles=false cancelable=false eventPhase=2 bitmapData=null byteArray=null vector=null]',
			new ShaderEvent("t").toString());
		Assert.equals('[ShaderEvent type="complete" bubbles=true cancelable=true eventPhase=2 bitmapData=null byteArray=null vector=null]',
			new ShaderEvent(ShaderEvent.COMPLETE, true, true).toString());
	}
}
