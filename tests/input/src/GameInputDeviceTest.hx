package;

#if !flash
#if lime
import lime.ui.Gamepad;
#end
import openfl.Lib;
import openfl.Vector;
import openfl.errors.Error;
import openfl.events.Event;
import openfl.ui.GameInputDevice;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import utest.Assert;
import utest.Test;

/**
	Expected values are what the ActionScript 3.0 reference says, since they cannot
	be had without a controller.
**/
@:access(lime.ui.Gamepad)
@:access(openfl.ui.GameInput)
@:access(openfl.ui.GameInputControl)
@:access(openfl.ui.GameInputDevice)
class GameInputDeviceTest extends Test
{
	private var device:GameInputDevice;

	public function setup():Void
	{
		device = new GameInputDevice("id", "name");
		device.enabled = true;
	}

	public function teardown():Void
	{
		device.stopCachingSamples();
	}

	public function test_new_():Void
	{
		var device = new GameInputDevice("id", "name");
		Assert.isFalse(device.enabled);
		Assert.equals(0, device.sampleInterval);
	}

	public function test_samples():Void
	{
		var x = device.getControlAt(0);
		var button = device.getControlAt(6);
		Assert.equals("AXIS_0", x.id);
		Assert.equals("BUTTON_0", button.id);

		x.value = 0.5;
		device.startCachingSamples(3, Vector.ofArray(["BUTTON_0", "AXIS_0"]));
		Assert.equals("0:", read());
		frame();
		x.value = -0.25;
		frame();
		button.value = 1;
		x.value = 0.25;
		// This change is over before the next sample
		x.value = -0.25;
		frame();
		Assert.equals("3:0,0.5,NaN,-0.25,1,NaN", read());
		// Reading clears the cache, but not what the values are compared with
		Assert.equals("0:", read());
		frame();
		x.value = 1;
		frame();
		Assert.equals("2:NaN,NaN,NaN,1", read());
	}

	public function test_oldest_samples_are_dropped():Void
	{
		device.startCachingSamples(2, Vector.ofArray(["AXIS_1"]));
		for (i in 0...5)
		{
			device.getControlAt(1).value = i / 8;
			frame();
		}
		Assert.equals("2:0.375,0.5", read());
	}

	public function test_append():Void
	{
		var data = new ByteArray();
		data.endian = Endian.LITTLE_ENDIAN;
		data.writeByte(7);
		data.position = 0;
		device.startCachingSamples(2, Vector.ofArray(["AXIS_0"]));
		device.getControlAt(0).value = 1;
		frame();
		Assert.equals(1, device.getCachedSamples(data, true));
		Assert.equals(9, data.length);
		data.position = 0;
		Assert.equals(7, data.readByte());
		Assert.equals(1.0, data.readDouble());
		Assert.equals(Endian.LITTLE_ENDIAN, data.endian);
		Assert.equals(0, device.getCachedSamples(data, true));
		Assert.equals(9, data.length);
		Assert.equals(0, device.getCachedSamples(data));
		Assert.equals(0, data.length);
	}

	public function test_enabled():Void
	{
		device.startCachingSamples(4, Vector.ofArray(["AXIS_0"]));
		device.enabled = false;
		frame();
		Assert.equals("0:", read());
		device.enabled = true;
		Assert.equals("0:", read());
		frame();
		device.enabled = false;
		Assert.equals("0:", read());
		device.enabled = true;
		Assert.equals("1:0", read());
	}

	public function test_sampleInterval():Void
	{
		device.sampleInterval = 100000;
		device.startCachingSamples(4, Vector.ofArray(["AXIS_0"]));
		frame();
		frame();
		Assert.equals("1:0", read());
		// as if the time had passed
		device.__sampleTime -= 99000;
		frame();
		Assert.equals("0:", read());
		device.__sampleTime -= 1000;
		frame();
		Assert.equals("1:NaN", read());
		frame();
		Assert.equals("0:", read());
	}

	public function test_start_again_and_stop():Void
	{
		device.startCachingSamples(4, Vector.ofArray(["AXIS_0"]));
		frame();
		device.startCachingSamples(4, Vector.ofArray(["AXIS_1"]));
		Assert.equals("0:", read());
		frame();
		// once a frame, not twice
		Assert.equals("1:0", read());
		frame();
		device.stopCachingSamples();
		Assert.equals("0:", read());
		frame();
		device.stopCachingSamples();
		Assert.equals("0:", read());
	}

	public function test_errors():Void
	{
		var invalid = "ArgumentError 2004 Error #2004: One of the parameters is invalid.";
		var range = "RangeError 2006 Error #2006: The supplied index is out of bounds.";
		var memory = "MemoryError 1000 Error #1000: The system is out of memory.";
		Assert.equals("ArgumentError 2007 Error #2007: Parameter data must be non-null.", errorOf(function() device.getCachedSamples(null)));
		Assert.equals("ArgumentError 2007 Error #2007: Parameter controls must be non-null.", errorOf(function() device.startCachingSamples(1, null)));
		Assert.equals(invalid, errorOf(function() device.startCachingSamples(1, new Vector<String>())));
		Assert.equals(invalid, errorOf(function() device.startCachingSamples(1, Vector.ofArray(["AXIS_0", "none"]))));
		Assert.equals(range, errorOf(function() device.startCachingSamples(0, Vector.ofArray(["AXIS_0"]))));
		Assert.equals(range, errorOf(function() device.startCachingSamples(-1, Vector.ofArray(["AXIS_0"]))));
		Assert.equals(memory, errorOf(function() device.startCachingSamples(16001, Vector.ofArray(["AXIS_0", "AXIS_1"]))));
		Assert.equals(memory, errorOf(function() device.startCachingSamples(0x7FFFFFFF, Vector.ofArray(["AXIS_0", "AXIS_1", "AXIS_2"]))));
		Assert.isNull(device.__sampledControls);
		device.startCachingSamples(16000, Vector.ofArray(["AXIS_0", "AXIS_1"]));
		Assert.notNull(device.__sampledControls);
	}

	#if lime
	public function test_rumble():Void
	{
		// A device that is not connected has nothing to rumble
		var gamepad = new Gamepad(1000);
		var device = new GameInputDevice("id", "name");
		device.rumble(1, 1, 100);
		device.__gamepad = gamepad;

		#if (js && html5 && lime >= "8.3.0")
		var calls:Array<String> = [];
		gamepad.__jsGamepad = cast {
			id: "pad",
			vibrationActuator: {
				playEffect: function(type:String, params:Dynamic)
				{
					calls.push([type, params.strongMagnitude, params.weakMagnitude, params.duration].join(" "));
				}
			}
		};

		device.rumble(0.75, 0.25, 200);
		device.rumble(2, -1, 100);
		// Both stop it
		device.rumble(1, 1, 0);
		device.rumble(1, 1, -5);
		Assert.equals("dual-rumble 0.75 0.25 200, dual-rumble 1 0 100, dual-rumble 0 0 0, dual-rumble 0 0 0", calls.join(", "));

		// The device that programs get has its gamepad
		var connected = openfl.ui.GameInput.__getDevice(gamepad);
		connected.rumble(1, 0.5, 10);
		Assert.equals("dual-rumble 1 0.5 10", calls[4]);
		openfl.ui.GameInput.__onGamepadDisconnect(gamepad);
		#else
		device.rumble(1, 1, 100);
		device.rumble(1, 1, 0);
		#end
		Assert.equals("id", device.id);
	}

	public function test_disconnect():Void
	{
		var gamepad = @:privateAccess new lime.ui.Gamepad(1234);
		var device = new GameInputDevice("id", "name");
		openfl.ui.GameInput.__devices.set(gamepad, device);
		device.startCachingSamples(1, Vector.ofArray(["AXIS_0"]));
		openfl.ui.GameInput.__onGamepadDisconnect(gamepad);
		Assert.isNull(device.__sampledControls);
	}
	#end

	private function errorOf(call:Void->Void):String
	{
		try
		{
			call();
		}
		catch (error:Error)
		{
			return error.name + " " + error.errorID + " " + error.message;
		}
		return "none";
	}

	private function frame():Void
	{
		Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
	}

	private function read():String
	{
		var data = new ByteArray();
		var count = device.getCachedSamples(data);
		data.position = 0;
		var values:Array<String> = [];
		while (data.bytesAvailable > 0)
		{
			var value = data.readDouble();
			values.push(Math.isNaN(value) ? "NaN" : Std.string(value));
		}
		return count + ":" + values.join(",");
	}
}
#end
