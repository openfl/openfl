package;

#if (lime && !flash)
import lime.ui.Gamepad;
#end
import openfl.ui.GameInputDevice;
import utest.Assert;
import utest.Test;

@:access(lime.ui.Gamepad)
@:access(openfl.ui.GameInput)
@:access(openfl.ui.GameInputDevice)
class GameInputDeviceTest extends Test
{
	#if (lime && !flash)
	public function test_rumble()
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
	#else
	public function test_flash()
	{
		Assert.isTrue(GameInputDevice.MAX_BUFFER_SIZE > 0);
	}
	#end
}
