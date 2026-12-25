package;

#if (lime && !flash)
import lime.ui.KeyCode;
#end
import openfl.ui.Keyboard;
import utest.Assert;
import utest.Test;

class KeyboardTest extends Test
{
	public function test_test()
	{
		var exists = Keyboard.A;

		Assert.notNull(exists);
	}

	public function test_stringConstants()
	{
		// AIR 32 gives these codes
		Assert.equals("\uF700", Keyboard.STRING_UPARROW);
		Assert.equals("\uF704", Keyboard.STRING_F1);
		Assert.equals("\uF70F", Keyboard.STRING_F12);
		Assert.equals("\uF727", Keyboard.STRING_INSERT);
		Assert.equals("\uF728", Keyboard.STRING_DELETE);
		Assert.equals("\uF729", Keyboard.STRING_HOME);
		Assert.equals("\uF72B", Keyboard.STRING_END);
		Assert.equals("\uF72C", Keyboard.STRING_PAGEUP);
		// On Neko, whose strings hold bytes, this was the page up key too
		Assert.notEquals(",", Keyboard.STRING_PAGEUP);
	}

	#if !flash
	public function test_charCodesOfNumberPad()
	{
		var keys = [
			Keyboard.NUMPAD_0, Keyboard.NUMPAD_9, Keyboard.NUMPAD_MULTIPLY, Keyboard.NUMPAD_ADD, Keyboard.NUMPAD_SUBTRACT, Keyboard.NUMPAD_DECIMAL,
			Keyboard.NUMPAD_DIVIDE
		];
		for (shift in [false, true])
		{
			Assert.equals("09*+-./", [for (key in keys) String.fromCharCode(@:privateAccess Keyboard.__getCharCode(key, shift))].join(""));
			Assert.equals(13, @:privateAccess Keyboard.__getCharCode(Keyboard.NUMPAD_ENTER, shift));
		}
	}
	#end

	#if (!lime || flash)
	@Ignored
	#end
	public function test_convertKeyCode()
	{
		#if (lime && !flash)
		// keys that have a Flash key code keep it
		Assert.equals(Keyboard.A, convert(KeyCode.A));
		Assert.equals(Keyboard.F15, convert(KeyCode.F15));

		// keys that Flash has no constant for get their Windows virtual-key code, as in desktop AIR
		Assert.equals(0x7F, convert(KeyCode.F16));
		Assert.equals(0x87, convert(KeyCode.F24));
		Assert.equals(0xAF, convert(KeyCode.VOLUME_UP));
		Assert.equals(0xB3, convert(KeyCode.AUDIO_PLAY));

		// the others give 0 rather than a code past Flash's 0-255 range
		Assert.equals(0, convert(KeyCode.BRIGHTNESS_DOWN));
		Assert.equals(0, convert(cast 0x40000200));
		Assert.equals(0, convert(cast 339));
		#end
	}

	#if (lime && !flash)
	private static function convert(key:KeyCode):Int
	{
		return @:privateAccess Keyboard.__convertKeyCode(key);
	}
	#end
}
