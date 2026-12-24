package;

#if (lime && !flash)
import lime.ui.Touch;
#end
import openfl.display.Sprite;
import openfl.errors.EOFError;
import openfl.errors.TypeError;
import openfl.events.TouchEvent;
#if (!flash || air)
import openfl.events.TouchEventIntent;
#end
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.Lib;
import utest.Assert;
import utest.Test;

class TouchEventTest extends Test
{
	public function test_altKey()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		var exists = touchEvent.altKey;

		Assert.notNull(exists);
	}

	public function test_ctrlKey()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		var exists = touchEvent.ctrlKey;

		Assert.notNull(exists);
	}

	public function test_isPrimaryTouchPoint()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		var exists = touchEvent.isPrimaryTouchPoint;

		Assert.notNull(exists);
	}

	public function test_localX()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		var exists = touchEvent.localX;

		Assert.notNull(exists);
	}

	public function test_localY()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		var exists = touchEvent.localY;

		Assert.notNull(exists);
	}

	public function test_pressure()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		var exists = touchEvent.pressure;

		Assert.notNull(exists);
	}

	public function test_relatedObject()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		touchEvent.relatedObject = new Sprite();
		var exists = touchEvent.relatedObject;

		Assert.notNull(exists);
	}

	public function test_shiftKey()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		var exists = touchEvent.shiftKey;

		Assert.notNull(exists);
	}

	public function test_sizeX()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		var exists = touchEvent.sizeX;

		Assert.notNull(exists);
	}

	public function test_sizeY()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		var exists = touchEvent.sizeY;

		Assert.notNull(exists);
	}

	public function test_stageX()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		var exists = touchEvent.stageX;

		Assert.isTrue(Math.isNaN(exists));
	}

	public function test_stageY()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		var exists = touchEvent.stageY;

		Assert.isTrue(Math.isNaN(exists));
	}

	public function test_touchPointID()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		var exists = touchEvent.touchPointID;

		Assert.notNull(exists);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		Assert.notNull(touchEvent);
	}

	public function test_updateAfterEvent()
	{
		// TODO: Confirm functionality

		var touchEvent = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		var exists = touchEvent.updateAfterEvent;

		Assert.notNull(exists);
	}

	// The expected values of the tests down to test_timestamp are what AIR 32 gives

	public function test_constants()
	{
		Assert.equals("proximityBegin", (TouchEvent.PROXIMITY_BEGIN : String));
		Assert.equals("proximityEnd", (TouchEvent.PROXIMITY_END : String));
		Assert.equals("proximityMove", (TouchEvent.PROXIMITY_MOVE : String));
		Assert.equals("proximityOut", (TouchEvent.PROXIMITY_OUT : String));
		Assert.equals("proximityOver", (TouchEvent.PROXIMITY_OVER : String));
		Assert.equals("proximityRollOut", (TouchEvent.PROXIMITY_ROLL_OUT : String));
		Assert.equals("proximityRollOver", (TouchEvent.PROXIMITY_ROLL_OVER : String));
		#if (!flash || air)
		Assert.equals("eraser", cast(TouchEventIntent.ERASER, String));
		Assert.equals("pen", cast(TouchEventIntent.PEN, String));
		Assert.equals("unknown", cast(TouchEventIntent.UNKNOWN, String));
		#end
	}

	public function test_isRelatedObjectInaccessible()
	{
		var event = new TouchEvent(TouchEvent.TOUCH_OUT);
		Assert.isFalse(event.isRelatedObjectInaccessible);
		event.isRelatedObjectInaccessible = true;
		Assert.isTrue(event.isRelatedObjectInaccessible);
	}

	#if (!flash || air)
	private function withSamples(samples:ByteArray, intent:TouchEventIntent = null):TouchEvent
	{
		return new TouchEvent(TouchEvent.TOUCH_MOVE, true, false, 0, false, 0, 0, 0, 0, 0, null, false, false, false, false, false, 0, intent, samples);
	}

	private function floats(count:Int):ByteArray
	{
		var bytes = new ByteArray();
		bytes.endian = Endian.BIG_ENDIAN;
		for (i in 0...count)
		{
			bytes.writeFloat(i + 0.5);
		}
		bytes.position = 0;
		return bytes;
	}

	private function read(bytes:ByteArray):Array<Float>
	{
		var result = [];
		bytes.position = 0;
		while (bytes.bytesAvailable > 0)
		{
			result.push(bytes.readFloat());
		}
		return result;
	}

	public function test_touchIntent()
	{
		Assert.equals("unknown", cast(new TouchEvent(TouchEvent.TOUCH_TAP).touchIntent, String));
		var event = withSamples(null, TouchEventIntent.PEN);
		Assert.equals("pen", cast(event.touchIntent, String));
		Assert.equals("pen", cast(cast(event.clone(), TouchEvent).touchIntent, String));
		event.touchIntent = TouchEventIntent.ERASER;
		Assert.equals("eraser", cast(event.touchIntent, String));
	}

	public function test_getSamples()
	{
		// a sample is three floats, and a rest that makes none is written but not counted
		var counts = [0, 0, 0, 1, 1, 1, 2];
		for (length in 0...counts.length)
		{
			var event = withSamples(floats(length));
			var buffer = new ByteArray();
			Assert.equals(counts[length], event.getSamples(buffer));
			Assert.equals(length * 4, buffer.length);
			Assert.equals(length * 4, buffer.position);
			Assert.same([for (i in 0...length) i + 0.5], read(buffer));
		}
	}

	public function test_getSamples_append()
	{
		var event = withSamples(floats(3));

		var buffer = new ByteArray();
		buffer.endian = Endian.BIG_ENDIAN;
		buffer.writeUTFBytes("abcdefgh");
		buffer.position = 2;
		Assert.equals(1, event.getSamples(buffer, true));
		// written at its position, not after its end
		Assert.equals(14, buffer.length);
		Assert.equals(14, buffer.position);
		buffer.position = 0;
		Assert.equals("ab", buffer.readUTFBytes(2));
		Assert.equals(0.5, buffer.readFloat());

		Assert.equals(1, event.getSamples(buffer));
		Assert.equals(12, buffer.length);
	}

	public function test_getSamples_endian()
	{
		// each ByteArray's own byte order counts
		var samples = new ByteArray();
		samples.endian = Endian.LITTLE_ENDIAN;
		for (value in [1, 2, 3])
		{
			samples.writeFloat(value);
		}
		samples.position = 0;
		var event = withSamples(samples);
		var buffer = new ByteArray();
		buffer.endian = Endian.BIG_ENDIAN;
		event.getSamples(buffer);
		Assert.equals(0x3F, buffer[0]);
		Assert.equals(0x80, buffer[1]);
		buffer.endian = Endian.LITTLE_ENDIAN;
		event.getSamples(buffer);
		Assert.equals(0x3F, buffer[3]);
		Assert.equals(0x80, buffer[2]);
	}

	public function test_getSamples_none()
	{
		var event = new TouchEvent(TouchEvent.TOUCH_MOVE);
		var buffer = new ByteArray();
		buffer.writeUTFBytes("ab");
		Assert.equals(0, event.getSamples(buffer, true));
		Assert.equals(2, buffer.length);
		Assert.equals(0, event.getSamples(buffer));
		Assert.equals(0, buffer.length);
	}

	public function test_getSamples_null()
	{
		var event = new TouchEvent(TouchEvent.TOUCH_MOVE);
		try
		{
			event.getSamples(null);
			Assert.fail();
		}
		catch (error:TypeError)
		{
			Assert.equals(2007, error.errorID);
			Assert.equals("Error #2007: Parameter bytes must be non-null.", error.message);
		}
	}

	public function test_samples_copied()
	{
		var samples = floats(3);
		var event = withSamples(samples);
		Assert.equals(12, samples.position);
		samples[0] = 255;
		var buffer = new ByteArray();
		buffer.endian = Endian.BIG_ENDIAN;
		event.getSamples(buffer);
		Assert.same([0.5, 1.5, 2.5], read(buffer));
	}

	public function test_samples_incomplete()
	{
		// bytes that make no float are left out
		var samples = floats(1);
		samples.length = 7;
		var buffer = new ByteArray();
		withSamples(samples).getSamples(buffer);
		Assert.equals(4, buffer.length);
		Assert.equals(4, samples.position);

		samples = floats(4);
		samples.position = 4;
		#if flash
		// as many are read as the whole ByteArray holds, wherever its position is
		Assert.raises(function() withSamples(samples), EOFError);
		#else
		// OpenFL has never thrown an error, and reads from the position
		buffer = new ByteArray();
		buffer.endian = Endian.BIG_ENDIAN;
		withSamples(samples).getSamples(buffer);
		Assert.same([1.5, 2.5, 3.5], read(buffer));
		Assert.equals(16, samples.position);
		#end
	}

	#if !flash
	public function test_clone_samples()
	{
		// In AIR 32, clone() of an event with samples throws an EOFError
		var buffer = new ByteArray();
		var clone:TouchEvent = cast withSamples(floats(3)).clone();
		Assert.equals(1, clone.getSamples(buffer));
	}
	#end

	public function test_isToolButtonDown()
	{
		var event = withSamples(null, TouchEventIntent.PEN);
		Assert.isFalse(event.isToolButtonDown(0));
		Assert.isFalse(event.isToolButtonDown(1));
		Assert.isFalse(event.isToolButtonDown(-1));
	}

	public function test_toString()
	{
		var text = new TouchEvent(TouchEvent.TOUCH_TAP, false, true, 3, true, 1, 2, 3, 4, 5, null, true, false, true, false, true, 6, TouchEventIntent.PEN,
			null, true).toString();
		// OpenFL has NaN for the stage's coordinates in every such event until it is dispatched, as AIR has with no localX
		Assert.equals('[TouchEvent type="touchTap" bubbles=false cancelable=true eventPhase=2 touchPointID=3 isPrimaryTouchPoint=true localX=1 localY=2 '
			+ #if flash 'stageX=0 stageY=0 ' #else 'stageX=NaN stageY=NaN ' #end + 'sizeX=3 sizeY=4 pressure=5 relatedObject=null ctrlKey=true altKey=false '
			+ 'shiftKey=true commandKey=false controlKey=true timestamp=6 touchIntent="pen" isTouchPointCanceled=true]',
			~/-?nan(\(ind\))?/gi.replace(text, "NaN"));
	}
	#end

	#if (!lime || flash)
	@Ignored
	#end
	public function test_timestamp()
	{
		#if (lime && !flash)
		if (Lib.current == null || Lib.current.stage == null)
		{
			Assert.pass("Skipping timestamp test without a stage");
			return;
		}

		var stage = Lib.current.stage;
		var touch = new Touch(0.5, 0.5, 4242, 0.0, 0.0, 1.0, 0);
		var timestamps:Array<Float> = [];
		var listener = function(event:TouchEvent):Void
		{
			timestamps.push(event.timestamp);
		};
		stage.addEventListener(TouchEvent.TOUCH_BEGIN, listener);
		stage.addEventListener(TouchEvent.TOUCH_END, listener);

		#if (lime >= "8.4.0")
		// the time the platform took the input, which Lime gives with each event
		Touch.onStart.__dispatchWithTimestamp(1234, touch);
		Touch.onEnd.__dispatchWithTimestamp(1300, touch);

		Assert.equals(1234, timestamps[0]);
		Assert.equals(1300, timestamps[1]);
		#else
		// older versions of Lime give no time, so it is the time of the dispatch
		var before = Lib.getTimer();
		Touch.onStart.dispatch(touch);
		Touch.onEnd.dispatch(touch);

		Assert.equals(2, timestamps.length);
		Assert.isTrue(timestamps[0] >= before && timestamps[1] >= timestamps[0]);
		#end

		stage.removeEventListener(TouchEvent.TOUCH_BEGIN, listener);
		stage.removeEventListener(TouchEvent.TOUCH_END, listener);
		#end
	}
}
