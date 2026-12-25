package;

import openfl.errors.Error;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.IMEEvent;
import openfl.system.Capabilities;
import openfl.system.IME;
import openfl.system.IMEConversionMode;
import openfl.system.System;
import utest.Assert;
import utest.Test;

// What Adobe AIR 32 gives with nothing composed, unless a comment says otherwise
class IMETest extends Test
{
	private function getErrorID(call:Void->Void):Int
	{
		try
		{
			call();
		}
		catch (e:Error)
		{
			return e.errorID;
		}
		return 0;
	}

	public function test_conversionModes()
	{
		Assert.equals("ALPHANUMERIC_FULL", Std.string(IMEConversionMode.ALPHANUMERIC_FULL));
		Assert.equals("ALPHANUMERIC_HALF", Std.string(IMEConversionMode.ALPHANUMERIC_HALF));
		Assert.equals("CHINESE", Std.string(IMEConversionMode.CHINESE));
		Assert.equals("JAPANESE_HIRAGANA", Std.string(IMEConversionMode.JAPANESE_HIRAGANA));
		Assert.equals("JAPANESE_KATAKANA_FULL", Std.string(IMEConversionMode.JAPANESE_KATAKANA_FULL));
		Assert.equals("JAPANESE_KATAKANA_HALF", Std.string(IMEConversionMode.JAPANESE_KATAKANA_HALF));
		Assert.equals("KOREAN", Std.string(IMEConversionMode.KOREAN));
		Assert.equals("UNKNOWN", Std.string(IMEConversionMode.UNKNOWN));
	}

	public function test_isSupported()
	{
		Assert.equals(Capabilities.hasIME, IME.isSupported);
		#if (!flash && lime)
		// Only native targets of Lime report what is composed
		Assert.equals(#if (js && html5) false #else true #end, IME.isSupported);
		#end
	}

	public function test_instance()
	{
		var ime = System.ime;
		Assert.notNull(ime);
		var dispatcher:EventDispatcher = ime;
		var event:Event = null;
		var listener = function(e:IMEEvent):Void event = e;
		dispatcher.addEventListener(IMEEvent.IME_COMPOSITION, listener);
		// Another access has the same listeners
		System.ime.dispatchEvent(new IMEEvent(IMEEvent.IME_COMPOSITION, false, false, "abc"));
		dispatcher.removeEventListener(IMEEvent.IME_COMPOSITION, listener);
		Assert.notNull(event);
		Assert.equals("abc", cast(event, IMEEvent).text);
	}

	// Commands do nothing while nothing is composed
	public function test_commands()
	{
		Assert.equals(0, getErrorID(function() IME.compositionAbandoned()));
		Assert.equals(0, getErrorID(function() IME.compositionSelectionChanged(0, 1)));
		assertNoEffect(getErrorID(function() IME.doConversion()));
		assertNoEffect(getErrorID(function() IME.setCompositionString("abc")));
	}

	private function assertNoEffect(errorID:Int):Void
	{
		#if flash
		// AIR throws this one on a desktop without input, where tests may run
		if (errorID == 2063) errorID = 0;
		#end
		Assert.equals(0, errorID);
	}

	public function test_null()
	{
		Assert.equals(2007, getErrorID(function() IME.setCompositionString(null)));
		Assert.equals(2007, getErrorID(function() IME.conversionMode = null));
	}

	#if !flash
	// The system does not tell its mode, nor can it be set. AIR throws this error too when it cannot set one
	public function test_mode()
	{
		Assert.equals(IMEConversionMode.UNKNOWN, IME.conversionMode);
		Assert.equals(2063, getErrorID(function() IME.conversionMode = IMEConversionMode.KOREAN));
		Assert.equals(IMEConversionMode.UNKNOWN, IME.conversionMode);

		var enabled = IME.enabled;
		Assert.equals(IME.isSupported, enabled);
		Assert.equals(0, getErrorID(function() IME.enabled = enabled));
		Assert.equals(2063, getErrorID(function() IME.enabled = !enabled));
		Assert.equals(enabled, IME.enabled);
	}
	#end
}
