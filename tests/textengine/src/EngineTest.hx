package;

import haxe.PosInfos;
import openfl.Vector;
import openfl.errors.Error;
import openfl.system.Capabilities;
import openfl.text.engine.ContentElement;
import utest.Assert;
import utest.Test;

/**
	What the tests of this group share. The expected values in all of them are what AIR 32
	on Windows gives.
**/
class EngineTest extends Test
{
	private function assertError(type:Class<Dynamic>, id:Int, call:Void->Void, ?parameter:String, ?pos:PosInfos):Void
	{
		try
		{
			call();
		}
		catch (e:Dynamic)
		{
			Assert.isOfType(e, type, pos);
			var error:Error = cast e;
			Assert.equals(id, error.errorID, pos);
			Assert.equals("Error #" + id + ": ", error.message.substr(0, 13), pos);
			if (parameter != null) Assert.isTrue(error.message.indexOf("Parameter " + parameter + " must be ") > -1, error.message, pos);
			return;
		}
		Assert.fail("no error", pos);
	}

	/** Every Windows has Arial, Courier New, Impact and Times New Roman. **/
	private function isWindows():Bool
	{
		#if html5
		return js.Browser.navigator.userAgent.indexOf("Windows") > -1;
		#elseif (!flash && lime_cffi && !windows && lime < "8.4.0")
		// OpenFL finds none of them then
		return false;
		#elseif sys
		// Capabilities.os is empty in a build without Lime's tools
		return Sys.systemName() == "Windows";
		#else
		return Capabilities.os != null && Capabilities.os.indexOf("Windows") == 0;
		#end
	}

	private function list(elements:Array<ContentElement>):Vector<ContentElement>
	{
		var result = new Vector<ContentElement>();
		for (element in elements) result.push(element);
		return result;
	}
}
