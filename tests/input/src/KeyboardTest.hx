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

	public function test_names()
	{
		var names = Keyboard.CharCodeStrings;
		Assert.equals(73, names.length);
		Assert.isTrue(names == Keyboard.CharCodeStrings);
		Assert.equals("Up,Down,Left,Right,F1,F2", names.slice(0, 6).join(","));
		Assert.equals("F35,Insert,Delete,Home,Begin,End,PgUp,PgDn,PrntScrn,ScrlLck,Pause,SysReq,Break,Reset,Stop,Menu,User,Sys,Print,ClrLn,ClrDsp,InsLn,DelLn",
			names.slice(38, 61).join(","));
		Assert.equals("InsChr,DelChr,Prev,Next,Select,Exec,Undo,Redo,Find,Help,ModeSw,PlayPause", names.slice(61).join(","));
	}

	public function test_locks()
	{
		var capsLock:Dynamic = Keyboard.capsLock;
		var numLock:Dynamic = Keyboard.numLock;
		Assert.isTrue((capsLock is Bool));
		Assert.isTrue((numLock is Bool));
	}

	public function test_isAccessible()
	{
		Assert.isTrue(Keyboard.isAccessible());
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
		#end
	}

	public function test_convertKeyCodeKeepsKeysWithoutFlashValue()
	{
		#if (lime && !flash)
		// programs compare with these numbers, which are not those of constants like Keyboard.BACK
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
