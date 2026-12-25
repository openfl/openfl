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

	#if (!lime || flash)
	@Ignored
	#end
	public function test_convertKeyCode()
	{
		#if (lime && !flash)
		// keys that have a Flash key code keep it
		Assert.equals(Keyboard.A, convert(KeyCode.A));
		Assert.equals(Keyboard.F15, convert(KeyCode.F15));
		#end
	}

	public function test_convertKeyCodeKeepsKeysWithoutFlashValue()
	{
		#if (lime && !flash)
		// programs compare with these numbers, as there are no constants
		Assert.equals(0x4000010E, convert(KeyCode.APP_CONTROL_BACK));
		Assert.equals(0x4000010C, convert(KeyCode.APP_CONTROL_SEARCH));
		Assert.equals(0x40000076, convert(KeyCode.MENU));
		Assert.equals(0x40000080, convert(KeyCode.VOLUME_UP));
		Assert.equals(0x40000105, convert(KeyCode.AUDIO_PLAY));
		Assert.equals(0x4000006B, convert(KeyCode.F16));
		Assert.equals(0x40000067, convert(KeyCode.NUMPAD_EQUALS));

		// letters of other alphabets have the code of their character
		Assert.equals(1092, convert(cast 1092));
		Assert.equals(339, convert(cast 339));
		Assert.equals(233, convert(cast 233));
		#else
		Assert.pass();
		#end
	}

	#if (lime && !flash)
	private static function convert(key:KeyCode):Int
	{
		return @:privateAccess Keyboard.__convertKeyCode(key);
	}
	#end
}
